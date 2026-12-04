# Comprobante de pago, avisos, direcciones, usuarios y foto del negocio (+ ajuste mayorista)

Fecha: 2026-12-01 · Rama: `app_movil` · Áreas: `supabase/` y `apps/app_movil` (Hz3r).
`apps/panel_web` (Jair103) **no se toca**; lo que el panel necesita queda en `docs/contrato.md`.

Origen: revisión del flujo de Hz3r con Jair103. Decisiones de Hz3r (2026-12-01):
efectivo sin comprobante; avisos dentro de la app ahora y push después; la foto es del negocio;
solo el titular de la bodega invita y desactiva usuarios.

## 1. Alcance y orden

| # | Pieza | Base | App |
|---|---|---|---|
| 1 | Tocar un precio por volumen fija la cantidad | — | sí |
| 2 | Comprobante de pago al contado (Yape/Plin, transferencia) | migración 8 | sí |
| 3 | Avisos dentro de la app (campana) | migración 9 | sí |
| 4 | Direcciones de entrega adicionales | migración 10 | sí |
| 5 | Usuarios del negocio (titular invita y desactiva) | migración 10 | sí |
| 6 | Foto del negocio | migración 10 | sí |

**No metas:** push con la app cerrada (necesita un proyecto de Firebase de Hz3r; la tabla
`dispositivos_push` ya existe y sirve después); verificar el comprobante desde la app (lo hace el
distribuidor en el panel registrando el pago como hoy); cambiar de titular; pantallas del panel.

**Anti-metas:** que una bodega lea comprobantes, avisos, direcciones o usuarios de otra; que el
panel deje de poder crear pedidos (sus llamadas a `crear_pedido` no cambian); que un pedido
con Yape/Plin o transferencia hecho por la bodega entre sin comprobante.

## 2. Tocar el tramo mayorista (solo app)

En el detalle del producto, cada fila de la tabla "Precios por volumen" se vuelve tocable. Tocar
la fila con desde = D fija la cantidad elegida en `max(1, D − ya_en_carrito)` (la base cobra la
línea sumada), acotada al máximo que se puede agregar. Si con eso no se alcanza D (falta stock),
se fija el máximo y se avisa "Solo quedan N disponibles". La fila resaltada sigue siendo la del
tramo de la línea sumada. Accesible: cada fila es un botón con su texto ("12 o más, S/ 5.20 c/u").

## 3. Comprobante de pago (migración 8)

**Base**
- Bucket privado `comprobantes` (5 MB, `image/jpeg`, `image/png`, `image/webp`). Ruta:
  `<distribuidor_id>/<cliente_id>/<uuid>.<ext>`.
- Políticas de `storage.objects` para ese bucket:
  - `insert`: cliente activo cuya bodega es la de la ruta (`privado.mi_cliente_en(carpeta1) = carpeta2`).
  - `select`: esa misma bodega, o admin/vendedor del distribuidor de la ruta, o el repartidor
    asignado a un pedido que use esa ruta.
  - Sin `update` ni `delete` para nadie (un comprobante enviado no se cambia).
- `pedidos.comprobante_ruta text` (nulo).
- `crear_pedido` se redefine con un parámetro más al final: `p_comprobante_ruta text default null`.
  Las llamadas existentes (panel) no cambian. Reglas, solo cuando quien llama es **cliente**:
  - contado + `billetera_digital` o `transferencia` → la ruta es obligatoria, debe empezar con
    `<p_distribuidor_id>/<su bodega>/` y existir en `storage.objects` del bucket; si no, `22023`
    con mensaje "Falta el comprobante de pago" o "Comprobante inválido".
  - contado + `efectivo`, o crédito → la ruta debe ser nula (`22023`).
  - Admin y vendedor pueden pasarla o no (sin exigencia).
  - La ruta se guarda en el pedido. La idempotencia no cambia.
- Para eliminar la versión anterior: `drop function` de la firma vieja y `create` de la nueva,
  con los mismos `grant`. La migración copia el cuerpo vigente (migración 6) y agrega solo lo
  anterior.

**App (carrito)**
- Con contado + Yape/Plin o transferencia aparece "Comprobante de pago": botón "Subir
  comprobante" (cámara o galería, `image_picker`, imagen reducida a 1600 px y calidad 80).
  Muestra la miniatura con "Cambiar" y "Quitar".
- Sin comprobante, `motivoBloqueo` devuelve 'Sube el comprobante de tu pago para enviar el
  pedido.' (después de la dirección y antes del crédito).
- La subida ocurre al elegir la imagen (con indicador y reintento); la ruta queda en
  `OpcionesPedido` y entra en la huella del intento (otro comprobante = otra clave).
- Si se cambia a efectivo o crédito, el comprobante se descarta de las opciones.
- `crear` envía `p_comprobante_ruta`. El detalle del pedido muestra "Comprobante enviado" con
  la miniatura (URL firmada de 10 min).
- Errores de subida: 'No se pudo subir el comprobante. Inténtalo de nuevo.'

**Panel (Jair103, documentado, no implementado aquí):** mostrar el comprobante del pedido con
una URL firmada (`createSignedUrl`) y registrar el pago como hoy.

## 4. Avisos dentro de la app (migración 9)

**Base**
- Tabla `notificaciones`: `id`, `distribuidor_id`, `perfil_id` (destinatario), `tipo`
  (`pedido_estado`, `pago_registrado`, `pago_anulado`), `titulo`, `cuerpo`, `pedido_id?`,
  `leida_en?`, `creado_en`. RLS: cada persona lee solo las suyas. Sin `insert`/`update`/`delete`
  directos.
- Se crean con triggers `security definer`:
  - `pedido_eventos` insert con `estado_anterior` no nulo → a cada membresía cliente **activa**
    de la bodega del pedido, salvo quien hizo el cambio. Textos:
    confirmado "Tu pedido #N fue confirmado"; en_camino "Tu pedido #N va en camino";
    listo_recojo "Tu pedido #N está listo para recoger"; entregado "Tu pedido #N fue entregado";
    cancelado "Tu pedido #N fue cancelado" + motivo en el cuerpo.
  - `pagos` insert → "Registramos tu pago de S/ X del pedido #N".
  - `pagos` update que llena `anulado_en` → "Se anuló un pago de S/ X del pedido #N".
- `marcar_notificaciones_leidas(p_ids uuid[] default null)`: marca las indicadas (o todas) del
  que llama. Devuelve cuántas marcó.
- `notificaciones` entra en la publicación `supabase_realtime`.
- Conserva 90 días: el trigger borra las del destinatario con más de 90 días al insertar.

**App**
- Campana en Inicio (hoy sin acción) con contador de no leídas (máx. "9+"), en vivo por Realtime
  filtrado por `perfil_id`.
- Pantalla `/inicio/avisos`: lista (más recientes primero, de 30 en 30), no leídas resaltadas;
  tocar un aviso lo marca leído y abre el pedido; "Marcar todo como leído". Vacío: "No tienes
  avisos".
- Al llegar un aviso con la app abierta: banner breve ("SnackBar") con "Ver".
- Un aviso de pedido o pago invalida pedidos, detalle y cuenta (las pantallas se ponen al día
  solas).
- Solo para el rol cliente; filtrado por el distribuidor activo.

## 5. Negocio: direcciones, usuarios y foto (migración 10)

### 5.1 Direcciones de entrega
- La dirección de `clientes_negocio` sigue siendo la **principal** (la edita el panel y "Datos
  del negocio"; nada cambia para el panel).
- Tabla `direcciones_entrega` para las **adicionales**: `id`, `distribuidor_id`, `cliente_id`,
  `etiqueta` (máx. 40, ej. "Almacén"), `direccion` (máx. 200), `referencia?` (máx. 200),
  `activo`, fechas. Máximo 10 activas por bodega.
- RLS: lectura para clientes activos de esa bodega y admin/vendedor del distribuidor (y el
  repartidor no la necesita: el pedido guarda la copia).
- `guardar_direccion_entrega(p_distribuidor_id, p_etiqueta, p_direccion, p_referencia default
  null, p_id default null) returns uuid` (crea o edita) y `desactivar_direccion_entrega(p_id)`:
  cualquier cliente activo de la bodega. Errores `42501`, `22023`, `P0006` (tope de 10).
- `crear_pedido` (la versión de la migración 8, se redefine otra vez en la 10 con
  `p_direccion_id uuid default null` al final): nulo → copia la principal como hoy; si no, debe
  ser activa, de la bodega y del distribuidor (si no, `22023`), y copia
  `direccion` + `' — Ref.: ' || referencia` si tiene. Solo aplica a despacho `reparto`; con
  `recojo` debe ser nula.
- **App:** Perfil → "Direcciones de entrega" (fila ya existe como "Próximamente"): lista con la
  principal arriba (con "Principal", se edita en Datos del negocio) y las adicionales (editar,
  eliminar con confirmación, "Agregar dirección"). En el carrito, con reparto: selector de
  dirección (principal por defecto); la elegida entra en las opciones y en la huella; si se
  desactiva, vuelve a la principal.

### 5.2 Usuarios del negocio
- `membresias.es_titular boolean not null default false`. Datos existentes: por cada bodega, la
  membresía cliente más antigua pasa a titular. Trigger en `membresias` insert: si es cliente y
  su bodega no tiene titular activo, nace titular.
- Lecturas nuevas (RLS): un cliente activo lee las membresías cliente de **su** bodega y el
  `nombre` de esas personas en `perfiles`; lee las invitaciones que él creó.
- `crear_invitacion_negocio(p_distribuidor_id) returns invitaciones`: solo el titular activo;
  rol cliente, su bodega, 7 días; máximo 5 invitaciones pendientes y 10 usuarios activos por
  bodega (`P0006`).
- `revocar_invitacion` se redefine para aceptar también al titular que la creó.
- `cambiar_estado_usuario_negocio(p_membresia_id, p_estado estado_membresia)`: solo el titular
  activo; la membresía debe ser cliente de su bodega y no la suya (`42501` / `22023`).
- **App:** Perfil → "Usuarios del negocio" (hoy "Próximamente"): lista de usuarios (nombre,
  "Titular", "Desactivado"), "Invitar usuario" (muestra el código grande, copiar y compartir por
  WhatsApp), invitaciones pendientes con "Revocar", y "Desactivar"/"Activar" para los demás.
  Quien no es titular ve la lista sin acciones y el texto "Solo el titular puede invitar o
  desactivar usuarios".

### 5.3 Foto del negocio
- `clientes_negocio.foto_url text` (nulo). Bucket público `negocios` (2 MB, jpeg/png/webp), ruta
  `<distribuidor_id>/<cliente_id>/<uuid>.<ext>`; `insert` y `delete` para clientes activos de esa
  bodega y admin del distribuidor; lectura pública por URL.
- `cambiar_foto_negocio(p_distribuidor_id, p_foto_url text)`: cualquier cliente activo; la URL
  debe apuntar a ese bucket y a la carpeta de su bodega, o ser nula para quitarla.
- **App:** en la tarjeta del perfil, la foto reemplaza las iniciales; tocarla ofrece "Cambiar
  foto" (cámara o galería, recorte cuadrado no requerido: se muestra en círculo con `cover`) y
  "Quitar foto". Imagen reducida a 800 px.

## 6. Pruebas

- SQL (`supabase/tests/`, una prueba por regla): comprobante exigido/prohibido por condición y
  método, ruta ajena o inexistente, panel sin exigencia; políticas del bucket; avisos por cada
  transición y por pagos, destinatarios correctos (no el actor, no otra bodega, no suspendidos),
  marcar leídas; direcciones (tope, ajena, desactivada, copia en el pedido, recojo); titular al
  migrar y al canjear, invitación del titular, límites, desactivar (no a sí mismo, no de otra
  bodega); foto con URL ajena.
- App: lógica pura (cantidad del tramo, motivo de bloqueo con comprobante, huella), widgets de
  cada pantalla, aislamiento por identidad.

## 7. Despliegue

Las migraciones 8, 9 y 10 se aplican a DEV cuando `supabase/tests/run.sh` y CI pasan
(CLAUDE.md). `docs/contrato.md` se actualiza en el mismo cambio, con un aviso para Jair103 de lo
que el panel puede usar (comprobante, foto, direcciones, usuarios).
