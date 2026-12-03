// Lógica pura del envío por Firebase Cloud Messaging (HTTP v1). Sin
// dependencias: solo `fetch` y Web Crypto, así corre igual en Deno (la Edge
// Function) y en Node (las pruebas).

/** Lo que hace falta de la cuenta de servicio de Firebase. */
export interface CuentaServicio {
  project_id: string;
  client_email: string;
  private_key: string;
  token_uri?: string;
}

/** La notificación tal como está en la tabla `notificaciones`. */
export interface Notificacion {
  id: string;
  distribuidor_id: string;
  perfil_id: string;
  pedido_id: string | null;
  titulo: string;
  cuerpo: string | null;
}

/** Qué pasó al mandar a un dispositivo. */
export type ResultadoEnvio = "enviado" | "token_invalido" | "fallo";

const ALCANCE = "https://www.googleapis.com/auth/firebase.messaging";
const URI_TOKEN = "https://oauth2.googleapis.com/token";

/**
 * Lee la cuenta de servicio del JSON que entrega Firebase. Lanza si le falta
 * algo: sin ella no se puede firmar nada.
 */
export function leerCuentaServicio(json: string): CuentaServicio {
  let cuenta: Partial<CuentaServicio>;
  try {
    cuenta = JSON.parse(json);
  } catch {
    throw new Error("FIREBASE_SERVICE_ACCOUNT no es un JSON válido");
  }
  if (!cuenta.project_id || !cuenta.client_email || !cuenta.private_key) {
    throw new Error(
      "A FIREBASE_SERVICE_ACCOUNT le falta project_id, client_email o private_key",
    );
  }
  return cuenta as CuentaServicio;
}

function base64Url(datos: Uint8Array | string): string {
  const bytes = typeof datos === "string"
    ? new TextEncoder().encode(datos)
    : datos;
  let binario = "";
  for (const b of bytes) binario += String.fromCharCode(b);
  return btoa(binario).replace(/\+/g, "-").replace(/\//g, "_").replace(
    /=+$/,
    "",
  );
}

function clavePrivadaEnBytes(pem: string): Uint8Array {
  const cuerpo = pem
    .replace(/-----BEGIN PRIVATE KEY-----/, "")
    .replace(/-----END PRIVATE KEY-----/, "")
    .replace(/\s+/g, "");
  const binario = atob(cuerpo);
  const bytes = new Uint8Array(binario.length);
  for (let i = 0; i < binario.length; i++) bytes[i] = binario.charCodeAt(i);
  return bytes;
}

/**
 * El JWT firmado (RS256) con el que la cuenta de servicio pide su token de
 * acceso. `ahora` va en segundos; vale una hora.
 */
export async function firmarJwt(
  cuenta: CuentaServicio,
  ahora: number,
): Promise<string> {
  const cabecera = base64Url(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const cuerpo = base64Url(JSON.stringify({
    iss: cuenta.client_email,
    scope: ALCANCE,
    aud: cuenta.token_uri ?? URI_TOKEN,
    iat: ahora,
    exp: ahora + 3600,
  }));
  const clave = await crypto.subtle.importKey(
    "pkcs8",
    clavePrivadaEnBytes(cuenta.private_key),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const firma = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    clave,
    new TextEncoder().encode(`${cabecera}.${cuerpo}`),
  );
  return `${cabecera}.${cuerpo}.${base64Url(new Uint8Array(firma))}`;
}

/** Cambia el JWT firmado por un token de acceso de Google. */
export async function pedirTokenDeAcceso(
  cuenta: CuentaServicio,
  ahora: number,
  pedir: typeof fetch = fetch,
): Promise<{ token: string; venceEn: number }> {
  const respuesta = await pedir(cuenta.token_uri ?? URI_TOKEN, {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: await firmarJwt(cuenta, ahora),
    }),
  });
  if (!respuesta.ok) {
    throw new Error(
      `Google no dio el token de acceso (${respuesta.status})`,
    );
  }
  const datos = await respuesta.json();
  return {
    token: datos.access_token as string,
    venceEn: ahora + Number(datos.expires_in ?? 3600),
  };
}

/**
 * El mensaje de FCM para un dispositivo. Lleva `notification` (el sistema lo
 * muestra aunque la app esté cerrada) y `data` con lo que la app necesita
 * para abrir el pedido al tocarlo. En `data` todo es texto.
 */
export function mensajeFcm(notificacion: Notificacion, token: string) {
  const data: Record<string, string> = {
    notificacion_id: notificacion.id,
    distribuidor_id: notificacion.distribuidor_id,
  };
  if (notificacion.pedido_id) data.pedido_id = notificacion.pedido_id;
  return {
    message: {
      token,
      notification: {
        title: notificacion.titulo,
        body: notificacion.cuerpo ?? "",
      },
      data,
      android: { priority: "HIGH" },
      apns: { payload: { aps: { sound: "default" } } },
    },
  };
}

/**
 * Cómo leer la respuesta de FCM. `token_invalido` es un dispositivo que ya
 * no existe (la app se desinstaló o el token caducó): hay que borrarlo.
 */
export function clasificarRespuesta(
  estado: number,
  cuerpo: string,
): ResultadoEnvio {
  if (estado >= 200 && estado < 300) return "enviado";
  if (estado === 404 || cuerpo.includes("UNREGISTERED")) {
    return "token_invalido";
  }
  // Un token mal formado también es 400 INVALID_ARGUMENT, pero ese código
  // sirve para otros errores del mensaje: solo cuenta si nombra el token.
  if (
    estado === 400 && cuerpo.includes("INVALID_ARGUMENT") &&
    /registration token|message\.token/i.test(cuerpo)
  ) {
    return "token_invalido";
  }
  return "fallo";
}

/** Manda la notificación a un dispositivo. */
export async function enviarADispositivo(
  opciones: {
    proyecto: string;
    tokenDeAcceso: string;
    notificacion: Notificacion;
    tokenDispositivo: string;
  },
  pedir: typeof fetch = fetch,
): Promise<ResultadoEnvio> {
  const respuesta = await pedir(
    `https://fcm.googleapis.com/v1/projects/${opciones.proyecto}/messages:send`,
    {
      method: "POST",
      headers: {
        "Authorization": `Bearer ${opciones.tokenDeAcceso}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify(
        mensajeFcm(opciones.notificacion, opciones.tokenDispositivo),
      ),
    },
  );
  return clasificarRespuesta(respuesta.status, await respuesta.text());
}

/** Compara dos textos sin revelar por el tiempo en qué carácter difieren. */
export function iguales(a: string, b: string): boolean {
  const x = new TextEncoder().encode(a);
  const y = new TextEncoder().encode(b);
  let diferencia = x.length ^ y.length;
  for (let i = 0; i < Math.max(x.length, y.length); i++) {
    diferencia |= (x[i] ?? 0) ^ (y[i] ?? 0);
  }
  return diferencia === 0;
}
