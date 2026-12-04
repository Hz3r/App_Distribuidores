// Pruebas de la lógica de envío. Corren con Deno (`deno test`) y con Node 22
// o superior:
//   node --experimental-strip-types --test supabase/functions/enviar-push/fcm_test.ts
import assert from "node:assert/strict";
import { generateKeyPairSync, createVerify } from "node:crypto";
import { test } from "node:test";

import {
  clasificarRespuesta,
  enviarADispositivo,
  firmarJwt,
  iguales,
  leerCuentaServicio,
  mensajeFcm,
  type Notificacion,
  pedirTokenDeAcceso,
} from "./fcm.ts";

const { privateKey, publicKey } = generateKeyPairSync("rsa", {
  modulusLength: 2048,
});
const cuenta = {
  project_id: "proyecto-demo",
  client_email: "push@proyecto-demo.iam.gserviceaccount.com",
  private_key: privateKey.export({ type: "pkcs8", format: "pem" }) as string,
};

const notificacion: Notificacion = {
  id: "n1",
  distribuidor_id: "d1",
  perfil_id: "p1",
  pedido_id: "ped-7",
  titulo: "Pedido #7 confirmado",
  cuerpo: "Tu distribuidor confirmó tu pedido.",
};

function decodificar(parte: string) {
  return JSON.parse(Buffer.from(parte, "base64url").toString("utf8"));
}

test("el JWT lleva la cuenta, el alcance de FCM y una firma RS256 válida", async () => {
  const jwt = await firmarJwt(cuenta, 1_800_000_000);
  const [cabecera, cuerpo, firma] = jwt.split(".");

  assert.deepEqual(decodificar(cabecera), { alg: "RS256", typ: "JWT" });
  assert.deepEqual(decodificar(cuerpo), {
    iss: cuenta.client_email,
    scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: "https://oauth2.googleapis.com/token",
    iat: 1_800_000_000,
    exp: 1_800_003_600,
  });
  const verificador = createVerify("RSA-SHA256").update(`${cabecera}.${cuerpo}`);
  assert.equal(verificador.verify(publicKey, firma, "base64url"), true);
});

test("pide el token de acceso con el JWT y devuelve cuándo vence", async () => {
  let pedido: { url: string; cuerpo: URLSearchParams } | undefined;
  const pedir = (async (url: string, opciones: RequestInit) => {
    pedido = { url, cuerpo: opciones.body as URLSearchParams };
    return new Response(
      JSON.stringify({ access_token: "ya29.demo", expires_in: 3599 }),
      { status: 200 },
    );
  }) as unknown as typeof fetch;

  const acceso = await pedirTokenDeAcceso(cuenta, 1000, pedir);

  assert.deepEqual(acceso, { token: "ya29.demo", venceEn: 4599 });
  assert.equal(pedido!.url, "https://oauth2.googleapis.com/token");
  assert.equal(
    pedido!.cuerpo.get("grant_type"),
    "urn:ietf:params:oauth:grant-type:jwt-bearer",
  );
  assert.equal(pedido!.cuerpo.get("assertion")!.split(".").length, 3);
});

test("si Google rechaza la cuenta, falla diciendo el código", async () => {
  const pedir = (async () =>
    new Response("{}", { status: 401 })) as unknown as typeof fetch;
  await assert.rejects(
    pedirTokenDeAcceso(cuenta, 1000, pedir),
    /token de acceso \(401\)/,
  );
});

test("el mensaje lleva título, cuerpo y los ids como texto", () => {
  assert.deepEqual(mensajeFcm(notificacion, "tok-1"), {
    message: {
      token: "tok-1",
      notification: {
        title: "Pedido #7 confirmado",
        body: "Tu distribuidor confirmó tu pedido.",
      },
      data: { notificacion_id: "n1", distribuidor_id: "d1", pedido_id: "ped-7" },
      android: { priority: "HIGH" },
      apns: { payload: { aps: { sound: "default" } } },
    },
  });
});

test("sin pedido ni cuerpo, el mensaje no manda nulos", () => {
  const mensaje = mensajeFcm(
    { ...notificacion, pedido_id: null, cuerpo: null },
    "tok-1",
  );
  assert.equal("pedido_id" in mensaje.message.data, false);
  assert.equal(mensaje.message.notification.body, "");
});

test("clasifica la respuesta de FCM", () => {
  assert.equal(clasificarRespuesta(200, "{}"), "enviado");
  assert.equal(clasificarRespuesta(404, "NOT_FOUND"), "token_invalido");
  assert.equal(
    clasificarRespuesta(400, '{"error":{"details":[{"errorCode":"UNREGISTERED"}]}}'),
    "token_invalido",
  );
  assert.equal(
    clasificarRespuesta(
      400,
      '{"error":{"status":"INVALID_ARGUMENT","message":"The registration token is not a valid FCM registration token"}}',
    ),
    "token_invalido",
  );
  // Un mensaje mal armado no es culpa del dispositivo: no se borra.
  assert.equal(
    clasificarRespuesta(400, '{"error":{"status":"INVALID_ARGUMENT","message":"Invalid JSON payload"}}'),
    "fallo",
  );
  assert.equal(clasificarRespuesta(500, "INTERNAL"), "fallo");
  assert.equal(clasificarRespuesta(429, "QUOTA_EXCEEDED"), "fallo");
});

test("manda al proyecto de la cuenta, con el token de acceso", async () => {
  let pedido: { url: string; opciones: RequestInit } | undefined;
  const pedir = (async (url: string, opciones: RequestInit) => {
    pedido = { url, opciones };
    return new Response('{"name":"projects/proyecto-demo/messages/1"}', {
      status: 200,
    });
  }) as unknown as typeof fetch;

  const resultado = await enviarADispositivo({
    proyecto: "proyecto-demo",
    tokenDeAcceso: "ya29.demo",
    notificacion,
    tokenDispositivo: "tok-1",
  }, pedir);

  assert.equal(resultado, "enviado");
  assert.equal(
    pedido!.url,
    "https://fcm.googleapis.com/v1/projects/proyecto-demo/messages:send",
  );
  const cabeceras = pedido!.opciones.headers as Record<string, string>;
  assert.equal(cabeceras.Authorization, "Bearer ya29.demo");
  assert.equal(
    JSON.parse(pedido!.opciones.body as string).message.token,
    "tok-1",
  );
});

test("la cuenta de servicio debe venir completa", () => {
  assert.equal(
    leerCuentaServicio(JSON.stringify(cuenta)).project_id,
    "proyecto-demo",
  );
  assert.throws(() => leerCuentaServicio(""), /JSON válido/);
  assert.throws(
    () => leerCuentaServicio('{"project_id":"x"}'),
    /client_email o private_key/,
  );
});

test("iguales compara sin atajos", () => {
  assert.equal(iguales("secreto", "secreto"), true);
  assert.equal(iguales("secreto", "secretx"), false);
  assert.equal(iguales("secreto", "secreto-largo"), false);
  assert.equal(iguales("", ""), true);
});
