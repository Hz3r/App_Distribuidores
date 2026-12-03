// Edge Function `enviar-push`: manda por Firebase Cloud Messaging una
// notificación de la tabla `notificaciones` a los dispositivos de su persona.
//
// La llama la base (trigger `notificaciones_pedir_push`, migración 12) con
// `{"notificacion_id": "<uuid>"}` y la cabecera `x-push-secreto`. No acepta
// el texto de la notificación desde fuera: lo lee de la tabla.
//
// Secretos de la función (nunca en el repositorio):
//   PUSH_SECRETO              el mismo valor que `push_secreto` en Vault
//   FIREBASE_SERVICE_ACCOUNT  el JSON de la cuenta de servicio de Firebase
// SUPABASE_URL y SUPABASE_SERVICE_ROLE_KEY los pone Supabase.

import {
  type CuentaServicio,
  enviarADispositivo,
  iguales,
  leerCuentaServicio,
  type Notificacion,
  pedirTokenDeAcceso,
} from "./fcm.ts";

declare const Deno: {
  env: { get(nombre: string): string | undefined };
  serve(manejador: (peticion: Request) => Response | Promise<Response>): void;
};

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

// El token de acceso de Google dura una hora: se reutiliza entre llamadas
// mientras la función siga viva.
let acceso: { token: string; venceEn: number } | null = null;

async function tokenDeAcceso(cuenta: CuentaServicio): Promise<string> {
  const ahora = Math.floor(Date.now() / 1000);
  if (acceso === null || acceso.venceEn - 60 <= ahora) {
    acceso = await pedirTokenDeAcceso(cuenta, ahora);
  }
  return acceso.token;
}

function responder(estado: number, cuerpo: Record<string, unknown>): Response {
  return new Response(JSON.stringify(cuerpo), {
    status: estado,
    headers: { "Content-Type": "application/json" },
  });
}

/** Lee o borra filas por la API de datos, con la clave de servicio. */
async function baseDeDatos(
  ruta: string,
  metodo: "GET" | "DELETE" = "GET",
): Promise<unknown[]> {
  const url = Deno.env.get("SUPABASE_URL")!;
  const clave = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const respuesta = await fetch(`${url}/rest/v1/${ruta}`, {
    method: metodo,
    headers: { apikey: clave, Authorization: `Bearer ${clave}` },
  });
  if (!respuesta.ok) {
    throw new Error(`La base respondió ${respuesta.status} a ${metodo} ${ruta}`);
  }
  return metodo === "GET" ? await respuesta.json() : [];
}

Deno.serve(async (peticion) => {
  if (peticion.method !== "POST") {
    return responder(405, { error: "Solo POST" });
  }
  const secreto = Deno.env.get("PUSH_SECRETO") ?? "";
  const recibido = peticion.headers.get("x-push-secreto") ?? "";
  if (secreto === "" || !iguales(secreto, recibido)) {
    return responder(401, { error: "No autorizado" });
  }

  let id: unknown;
  try {
    id = (await peticion.json())?.notificacion_id;
  } catch {
    id = null;
  }
  if (typeof id !== "string" || !UUID.test(id)) {
    return responder(400, { error: "Falta notificacion_id" });
  }

  try {
    const cuenta = leerCuentaServicio(
      Deno.env.get("FIREBASE_SERVICE_ACCOUNT") ?? "",
    );
    const [notificacion] = await baseDeDatos(
      `notificaciones?id=eq.${id}&select=id,distribuidor_id,perfil_id,pedido_id,titulo,cuerpo`,
    ) as Notificacion[];
    if (!notificacion) return responder(404, { error: "No existe" });

    const dispositivos = await baseDeDatos(
      `dispositivos_push?perfil_id=eq.${notificacion.perfil_id}&select=id,token`,
    ) as { id: string; token: string }[];
    if (dispositivos.length === 0) return responder(200, { enviados: 0 });

    const token = await tokenDeAcceso(cuenta);
    let enviados = 0;
    let fallos = 0;
    const invalidos: string[] = [];
    for (const dispositivo of dispositivos) {
      const resultado = await enviarADispositivo({
        proyecto: cuenta.project_id,
        tokenDeAcceso: token,
        notificacion,
        tokenDispositivo: dispositivo.token,
      });
      if (resultado === "enviado") enviados++;
      else if (resultado === "token_invalido") invalidos.push(dispositivo.id);
      else fallos++;
    }
    // Un dispositivo que Firebase ya no reconoce no vuelve a servir.
    if (invalidos.length > 0) {
      await baseDeDatos(
        `dispositivos_push?id=in.(${invalidos.join(",")})`,
        "DELETE",
      );
    }
    return responder(200, { enviados, fallos, borrados: invalidos.length });
  } catch (error) {
    console.error("No se pudo enviar el push:", error);
    return responder(500, { error: "No se pudo enviar el push" });
  }
});
