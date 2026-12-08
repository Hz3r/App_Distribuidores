# Contrato: esquema, modelos, estados y tema

> **Estado: VIGENTE.** Aplicado a Supabase DEV el 2026-11-22. PROD aún no.
> Las pruebas corren en PostgreSQL 16 local, con un esquema `auth` y `storage` simulado
> (`supabase/tests/soporte/supabase_shim.sql`); en CI corren sobre PostgreSQL 17.

Este documento es la fuente de verdad del contrato entre la app móvil, el panel web y Supabase.
Si cambias un campo, un estado o una regla aquí, avisa al otro socio antes de tocar código.
Describe el esquema tal como está en `supabase/migrations/`; si hay diferencia, manda la migración
y este documento se corrige.

---

## 1. Convenciones

| Tema | Regla |
|---|---|
| Multi-tenant | Toda tabla de negocio tiene `distribuidor_id`. RLS activo en todas las tablas de `public`. |
| Aislamiento | Las tablas hijas llevan su propio `distribuidor_id` y apuntan al padre con clave foránea compuesta `(x_id, distribuidor_id)`: es imposible cruzar distribuidores. |
| Montos | `bigint` en **céntimos**, con sufijo `_centimos`. Nunca `double` ni `numeric`. |
| Nombres en BD | `snake_case`, en español. |
| Nombres en Dart | `camelCase`. El mapeo a `snake_case` es automático (`build.yaml` de `core`). |
| Fechas | `timestamptz` en UTC. Las fechas de calendario (`vence_en`, periodos) son `date`, calculadas en la zona horaria del distribuidor. Las apps cuentan "hoy", días y meses, y muestran horas, en la zona del distribuidor, no en la del dispositivo: por ahora **America/Lima, UTC−5 fijo** para cualquier `zona_horaria` (`app_movil`: `desfaseZonaDistribuidor`; `panel_web`: `shared/zona_horaria.dart`). Las fechas `date` se usan tal cual, sin convertir. Con un distribuidor fuera de Perú, las dos apps pasan juntas a la zona exacta. |
| IDs | `uuid`, generados con `gen_random_uuid()`. |
| Marcas de tiempo | Toda tabla tiene `creado_en`. Las editables tienen `actualizado_en`, mantenido por el trigger `privado.tg_actualizado_en()`. |
| Esquemas | `public`: tablas y funciones que la app llama (Data API). `privado`: funciones auxiliares, **no** expuesto; `authenticated` solo tiene `usage`, `anon` nada. |
| Escritura | Lo que mueve stock, pedidos, pagos, membresías, invitaciones y la plataforma se escribe **solo con funciones** (`supabase.rpc(...)`). La app no hace `insert`/`update` sobre esas tablas. |
| Permisos | Cada migración revoca todo a `anon` y `authenticated` y otorga solo lo de la matriz (sección 2). `anon` no tiene acceso a ninguna tabla ni función, **salvo una excepción**: puede ejecutar `consultar_invitacion` (sección 3), para validar el código antes de tener cuenta. |
| Distribuidor activo | La app guarda cuál distribuidor está seleccionado y lo manda como filtro o parámetro (`distribuidor_id`). La BD nunca confía en ese valor: siempre verifica la membresía. |
| Cambios de esquema | Solo con una migración nueva en `supabase/migrations/`. Nunca se edita una migración ya aplicada. |

---

## 2. Esquema de base de datos

Migraciones, en orden (cada una pasa sus pruebas sin las siguientes):

| # | Archivo | Módulo |
|---|---|---|
| 1 | `supabase/migrations/20261122100000_identidad_y_acceso.sql` | Distribuidores, perfiles, bodegas, membresías, invitaciones, dispositivos |
| 2 | `supabase/migrations/20261122110000_catalogo_e_inventario.sql` | Catálogo, listas de precios, stock, bucket `catalogo` |
| 3 | `supabase/migrations/20261122120000_pedidos.sql` | Pedidos, líneas, eventos, crédito de la bodega, Realtime |
| 4 | `supabase/migrations/20261122130000_cobros.sql` | Pagos de pedidos |
| 5 | `supabase/migrations/20261122140000_plataforma.sql` | Planes, suscripciones, alta de distribuidores |
| 6 | `supabase/migrations/20261122150000_ajustes_post_revision.sql` | Ajustes tras la revisión: catálogo visible para cliente y repartidor, `crear_pedido` rechaza categorías inactivas, `execute` de `public.rls_auto_enable()` |
| 7 | `supabase/migrations/20261125100000_registro_por_invitacion.sql` | Registro por invitación: `intentos_consulta`, `consultar_invitacion` (sin sesión), `completar_datos_negocio`. Aplicada en DEV el 2026-11-25 |
| 8 | `supabase/migrations/20261202100000_imagen_de_categoria.sql` | Imagen de la categoría: `categorias.imagen_url` y sus permisos por columna. Aplicada en DEV el 2026-12-02 |
| 9 | `supabase/migrations/20261202110000_producto_solo_contado.sql` | Productos que solo se venden al contado: `productos.acepta_credito`, sus permisos por columna y la regla en `crear_pedido`. Aplicada en DEV el 2026-12-02 |
| 10 | `supabase/migrations/20261203100000_app_cliente_comprobante_direcciones_avisos.sql` | App del cliente: foto de perfil (`perfiles.avatar_ruta`, bucket `avatares`), `direcciones_entrega`, comprobante de pago (bucket `comprobantes`, `pedidos.comprobante_ruta`), `crear_pedido` con dirección y comprobante, `notificaciones` y `usuarios_de_mi_negocio`. Aplicada en DEV el 2026-12-02 |
| 11 | `supabase/migrations/20261203110000_comprobantes_de_pago.sql` | Revisión de comprobantes de pago: `comprobantes_pago`, `enviar_comprobante_pago`, `aprobar_comprobante_pago`, `rechazar_comprobante_pago`, el comprobante adjunto al pedir entra a la revisión (trigger `pedidos_comprobante_al_pedir`) y Realtime. Usa el bucket `comprobantes` de la migración 10. Aplicada en DEV el 2026-12-02 |
| 12 | `supabase/migrations/20261204100000_notificaciones_push.sql` | Notificaciones push: trigger `notificaciones_pedir_push` (llama por `pg_net` a la Edge Function `enviar-push`) y `quitar_dispositivo` |

### Tipos (enums)

| Enum | Valores | Módulo |
|---|---|---|
| `estado_distribuidor` | `prueba`, `activo`, `suspendido`, `cancelado` | 1 |
| `rol_membresia` | `admin`, `vendedor`, `repartidor`, `cliente` | 1 |
| `estado_membresia` | `activa`, `suspendida` | 1 |
| `tipo_movimiento_stock` | `ingreso`, `ajuste`, `reserva`, `liberacion`, `salida` | 2 |
| `estado_pedido` | `recibido`, `confirmado`, `en_camino`, `listo_recojo`, `entregado`, `cancelado` | 3 |
| `despacho_pedido` | `recojo`, `reparto` | 3 |
| `condicion_pago` | `contado`, `credito` | 3 |
| `metodo_pago` | `efectivo`, `billetera_digital` (Yape, Plin), `transferencia` | 3 |
| `estado_pago` | `pendiente`, `parcial`, `pagado` | 3 |
| `estado_suscripcion` | `prueba`, `activa`, `vencida`, `cancelada` | 5 |
| `estado_comprobante` | `pendiente`, `aprobado`, `rechazado` | migración 11 |

Los enums `rol_usuario` y `tipo_presentacion` del borrador ya no existen.

### Tablas

Todas tienen `creado_en` y, salvo `contadores_pedido` (su pk es `distribuidor_id`), un `id uuid`
(pk) con default `gen_random_uuid()`; en `perfiles` el `id` no tiene default (es el de
`auth.users`). Las marcadas con ✎ tienen `actualizado_en`.
`?` = admite nulo.

#### Módulo 1: identidad y acceso

| Tabla | Propósito | Columnas |
|---|---|---|
| `distribuidores` ✎ | Tenant | `nombre`, `slug` (único), `rubro?`, `documento?` (RUC), `telefono?`, `estado` (`estado_distribuidor`, def. `prueba`), `moneda` (3 letras, def. `PEN`), `zona_horaria` (def. `America/Lima`), `config_tema` (jsonb, def. `{}`; ver sección 6) |
| `perfiles` ✎ | Persona, `id` = `auth.users.id` (borrado en cascada) | `nombre` (def. `''`), `telefono?`, `es_super_admin` (def. `false`); de la migración 10: `avatar_ruta?` |
| `clientes_negocio` ✎ | Bodega o tienda cliente | `distribuidor_id`, `nombre_negocio`, `documento?`, `direccion?`, `referencia?`, `telefono?`, `activo` (def. `true`); del módulo 2: `lista_precios_id?`; del módulo 3: `credito_habilitado` (def. `false`), `limite_credito_centimos?`, `plazo_credito_dias?` |
| `membresias` ✎ | Vínculo persona–distribuidor | `perfil_id`, `distribuidor_id`, `rol`, `estado` (def. `activa`), `cliente_negocio_id?` |
| `invitaciones` ✎ | Código de un solo uso | `distribuidor_id`, `codigo` (único en la plataforma), `rol`, `cliente_negocio_id?`, `creada_por?`, `vence_en`, `usada_por?`, `usada_en?`, `revocada_en?` |
| `intentos_canje` | Freno a quien adivina códigos | `perfil_id`, `exitoso` |
| `intentos_consulta` | Freno, por dirección de red, a quien consulta códigos sin sesión (migración 7). Sin `distribuidor_id`: el código consultado puede no existir | `direccion_red` (ver `consultar_invitacion`, máx. 64 caracteres), `exitoso`. Cada consulta borra los de su dirección con más de 1 día |
| `dispositivos_push` ✎ | Token de notificaciones | `perfil_id`, `token` (único), `plataforma` (`android`, `ios` o `web`) |
| `direcciones_entrega` ✎ | Otras direcciones a las que pide una bodega (migración 10) | `distribuidor_id`, `cliente_negocio_id`, `etiqueta` (no vacía, máx. 40), `direccion` (no vacía, máx. 200), `referencia?` (máx. 200). Máximo 10 por bodega (`22023`) |
| `notificaciones` | Aviso para una persona (migración 10) | `distribuidor_id`, `perfil_id` (borrado en cascada), `pedido_id?`, `titulo`, `cuerpo` (def. `''`), `leida_en?` |

Reglas:
- `membresias` es única por (`perfil_id`, `distribuidor_id`): un solo rol por distribuidor.
- `membresias.cliente_negocio_id` e `invitaciones.cliente_negocio_id` son obligatorios si el rol es
  `cliente` y nulos en los demás (`check`). Varias personas pueden pertenecer a la misma bodega.
- `perfiles` lo crea el trigger `crear_perfil` al insertarse la fila en `auth.users`: copia
  `auth.users.phone` a `telefono` y `raw_user_meta_data ->> 'nombre'` a `nombre`. La migración 1
  también crea el perfil de las cuentas que ya existían antes de aplicarse (mismo criterio).
- El trigger `sincronizar_telefono` (`after update of phone` en `auth.users`) mantiene
  `perfiles.telefono` igual a `auth.users.phone` cuando la cuenta cambia de teléfono.
- Una invitación cuenta como usada cuando `usada_en` no es nulo (`usada_por` queda nulo si se
  borra la cuenta que la canjeó).
- **Una membresía cuenta solo si está `activa` y, si es de cliente, su bodega está activa.**
  Desactivar una bodega corta el acceso de todas sus personas.
- Clientes del distribuidor: `clientes_negocio` no se borra (no hay `delete`); se desactiva.
- **Foto de perfil (migración 10):** `perfiles.avatar_ruta` guarda la **ruta** dentro del bucket
  `avatares` (`<perfil_id>/<archivo>`, `check`), nunca una URL: así nadie pone en su perfil una
  imagen de otro sitio. La app arma la URL con `storage.from('avatares').getPublicUrl(ruta)`.
  El bucket es de lectura pública por URL; cada persona sube, reemplaza y borra solo en su
  carpeta. Acepta `image/jpeg`, `image/png` e `image/webp` de hasta 2 MB.
- **Direcciones de entrega (migración 10):** la dirección del negocio sigue en
  `clientes_negocio.direccion`; `direcciones_entrega` guarda las demás (otro local, un almacén).
  La bodega las crea, edita y borra directo por la API (RLS); admin y vendedor las leen. El
  pedido no las referencia: `crear_pedido` copia su texto.
- **Notificaciones (migración 10):** las crea el trigger `pedido_eventos_notificar` (una por
  persona): a cada persona con membresía de cliente **activa** en la bodega del pedido, salvo a
  quien hizo el cambio (`hecho_por`). Evento de creación → "Pedido #N registrado" (le llega a los
  compañeros de quien pidió, y a todos si lo registró el distribuidor); cada cambio de estado →
  "Pedido #N confirmado / en camino / listo para recoger / entregado / cancelado" (el cancelado
  lleva el motivo en `cuerpo`). Cada persona lee solo las suyas y las marca con
  `marcar_notificaciones_leidas`. Están en la publicación `supabase_realtime`. Todavía no hay
  push (FCM): son avisos dentro de la app.
- Trigger de protección de `clientes_negocio` (en `insert` y `update`, solo con sesión; no aplica
  al rol de servicio): nadie cambia `id` ni `distribuidor_id`, ni siquiera el admin; solo el admin
  asigna o cambia `lista_precios_id` y las columnas de crédito, también al crear la bodega. El
  vendedor que lo intenta recibe `42501`.

#### Módulo 2: catálogo e inventario

| Tabla | Propósito | Columnas |
|---|---|---|
| `categorias` ✎ | Agrupa productos | `distribuidor_id`, `nombre`, `orden` (def. 0), `activo`; de la migración 8: `imagen_url?` |
| `productos` ✎ | Lo que se inventaría | `distribuidor_id`, `categoria_id?`, `nombre`, `descripcion?`, `marca?`, `sku?` (único por distribuidor; nulo o no vacío), `imagen_url?`, `unidad_base` (texto libre, def. `unidad`), `stock_fisico` (def. 0), `stock_comprometido` (def. 0), `activo`; de la migración 9: `acepta_credito` (def. `true`) |
| `presentaciones` ✎ | Lo que se vende | `distribuidor_id`, `producto_id`, `nombre`, `factor` (> 0), `precio_base_centimos` (≥ 0), `orden`, `activo` |
| `precios_volumen` ✎ | Precio desde cierta cantidad | `distribuidor_id`, `presentacion_id`, `cantidad_minima` (> 0), `precio_centimos` (≥ 0); único por (`presentacion_id`, `cantidad_minima`) |
| `listas_precios` ✎ | Lista opcional por tipo de cliente | `distribuidor_id`, `nombre`, `activo` |
| `precios_lista` ✎ | Precio de una presentación en una lista | `distribuidor_id`, `lista_precios_id`, `presentacion_id`, `precio_centimos` (≥ 0); único por (`lista_precios_id`, `presentacion_id`) |
| `movimientos_stock` | Historial de inventario, solo inserción | `distribuidor_id`, `producto_id`, `tipo`, `delta_fisico`, `delta_comprometido`, `pedido_id?`, `hecho_por?`, `nota?` |

Reglas de stock:
- El stock es **por producto, en unidades base**. Cada presentación descuenta `cantidad × factor`
  (una caja x12 descuenta 12 botellas).
- `check (0 <= stock_comprometido <= stock_fisico)` (`productos_stock_check`).
- **Disponible = `stock_fisico` − `stock_comprometido`.** El disponible de una presentación es
  `disponible / factor` redondeado hacia abajo. Lo calcula la app; no se guarda.
- Nadie escribe `stock_fisico` ni `stock_comprometido` directamente: los grants por columna
  excluyen esas columnas del `insert` y del `update`, incluso para el admin. Un producto nuevo nace
  con stock 0; el stock inicial solo entra con `registrar_movimiento_stock` (tipo `ingreso`) o con
  el rol de servicio (seed).
- `reserva`, `liberacion` y `salida` los generan únicamente las funciones de pedidos.
- Catálogo y listas se desactivan (`activo = false`), no se borran: los pedidos los referencian.
  Solo `precios_volumen` y `precios_lista` admiten `delete` (del admin).
- Una lista de precios inactiva no es visible para el cliente ni se usa al calcular el precio.
- **Visibilidad para cliente y repartidor** (migración 6): solo ven lo que se puede pedir.
  - `categorias`: las activas.
  - `productos`: activos y con su categoría activa (un producto sin categoría basta con que esté
    activo).
  - `presentaciones`: activas y de un producto visible según la regla anterior.
  - `precios_volumen` y `precios_lista`: solo los de presentaciones visibles; de `precios_lista`,
    además, solo los de la lista activa de su bodega (el repartidor no ve ninguno).
  - Admin, vendedor y Super Admin ven todo, activo o no. Desactivar un producto o una categoría
    oculta sus presentaciones y precios a las bodegas, y `crear_pedido` los rechaza con `P0002`
    (también al admin y al vendedor; la regla de la categoría, desde la migración 6).

**Imágenes (Storage):** bucket `catalogo`, de lectura pública por URL, con rutas
`<distribuidor_id>/...`. Solo el admin de ese distribuidor sube, reemplaza, borra (y lista) dentro
de su carpeta. Aquí van las fotos de productos (`<distribuidor_id>/productos/`), las de
categorías (`<distribuidor_id>/categorias/`, desde la migración 8) y el logo
(`<distribuidor_id>/marca/`). El bucket acepta solo `image/jpeg`, `image/png` e `image/webp`, de
hasta 5 MB (`file_size_limit` 5242880).

`categorias.imagen_url` guarda la URL pública de la foto, igual que `productos.imagen_url`. Si es
nula, la app muestra un icono. La escribe solo el admin (políticas de `categorias`); la leen todos
los que leen la categoría.

#### Módulo 3: pedidos

| Tabla | Propósito | Columnas |
|---|---|---|
| `pedidos` ✎ | Pedido de una bodega | `distribuidor_id`, `numero` (correlativo, único por distribuidor), `cliente_id` (bodega), `creado_por?`, `repartidor_id?`, `estado` (def. `recibido`), `despacho`, `direccion_entrega?`, `nota_cliente?`, `total_centimos` (≥ 0), `condicion_pago`, `metodo_pago?`, `estado_pago` (def. `pendiente`), `saldo_pendiente_centimos` (entre 0 y el total), `plazo_credito_dias?`, `vence_en?` (`date`), `motivo_cancelacion?`, `clave_idempotencia` (única por bodega), `entregado_en?`; de la migración 10: `comprobante_ruta?` (única si no es nula) |
| `pedido_items` | Líneas del pedido | `distribuidor_id`, `pedido_id`, `presentacion_id`, `producto_id`, `nombre_producto`, `nombre_presentacion`, `factor`, `cantidad` (> 0), `precio_unitario_centimos`, `subtotal_centimos` (= precio × cantidad); una línea por presentación |
| `pedido_eventos` | Línea de tiempo | `distribuidor_id`, `pedido_id`, `estado_anterior?` (nulo en el evento de creación), `estado_nuevo`, `hecho_por?`, `nota?` |
| `contadores_pedido` ✎ | Correlativo por distribuidor | `distribuidor_id` (pk), `ultimo_numero`. Lo crea `crear_pedido` la primera vez. Sin acceso para nadie. |

Columnas de crédito que este módulo agrega a `clientes_negocio`: si `credito_habilitado` es `true`,
`limite_credito_centimos` y `plazo_credito_dias` son obligatorios y mayores a cero (`check`). No
existe el crédito sin límite.

Reglas:
- `pedido_items` guarda una copia del nombre, el factor y el precio del momento de la compra.
  Editar el catálogo después no altera pedidos anteriores.
- `direccion_entrega` es una copia de `clientes_negocio.direccion` al crear el pedido o, desde la
  migración 10, de la dirección elegida (`p_direccion_entrega_id`): su `direccion` y, si tiene,
  ` (Ref.: <referencia>)`. `nota_cliente` es `p_nota` de `crear_pedido`.
- **Comprobante de pago (migración 10):** `comprobante_ruta` es la ruta del archivo en el bucket
  privado `comprobantes` (`<distribuidor_id>/<cliente_negocio_id>/<archivo>`). La bodega sube y
  lee los suyos; admin y vendedor leen los de su distribuidor (para verlo, una URL firmada:
  `storage.from('comprobantes').createSignedUrl(ruta, segundos)`). Nadie los reemplaza ni los
  borra por la API. Acepta `image/jpeg`, `image/png` e `image/webp` de hasta 5 MB. Un comprobante
  sirve para un solo pedido. Adjuntarlo **no registra un pago**: el distribuidor lo revisa y
  registra el pago. Desde la migración 11 esa revisión es la de `comprobantes_pago` (módulo 4):
  al crearse el pedido nace un comprobante `pendiente` por el total, y aprobarlo registra el
  pago.
- `plazo_credito_dias` es una copia del plazo de la bodega al crear un pedido a crédito (nulo en
  contado, `check`). `vence_en` se calcula con **ese** valor al entregar: si después cambia o se
  quita el crédito de la bodega, el vencimiento del pedido no cambia.
- `metodo_pago` del pedido es solo informativo (cómo piensa pagar); los pagos reales van en `pagos`.
- Las claves foráneas hacia catálogo y bodegas no tienen acción en cascada: se desactivan, no se
  borran.
- **Realtime:** `pedidos`, `pedido_eventos` y (desde la migración 11) `comprobantes_pago` están en la publicación `supabase_realtime`. RLS
  aplica igual a las suscripciones.

#### Módulo 4: cobros

| Tabla | Propósito | Columnas |
|---|---|---|
| `pagos` ✎ | Pago total o parcial de un pedido | `distribuidor_id`, `pedido_id`, `cliente_id`, `monto_centimos` (> 0), `metodo` (`metodo_pago`), `referencia?`, `nota?`, `registrado_por?`, `anulado_en?`, `anulado_por?` |

Reglas:
- Un pago nunca se borra ni se edita: anularlo llena `anulado_en` y `anulado_por` y agrega
  `Anulado: <motivo>` a `nota` (en una línea nueva).
- `pagos.cliente_id` es la bodega del pedido. Lo fija `registrar_pago`; no hay una restricción
  que lo compare con `pedidos.cliente_id`.
- El saldo y el estado de pago viven en `pedidos`; solo los mueven `registrar_pago` y `anular_pago`.
  `estado_pago`: saldo 0 → `pagado`; saldo igual al total → `pendiente`; otro → `parcial`.

**Comprobantes de pago (migración 11)**

| Tabla | Propósito | Columnas |
|---|---|---|
| `comprobantes_pago` ✎ | Aviso de la bodega de que ya pagó un pedido, con la foto del comprobante | `distribuidor_id`, `pedido_id`, `cliente_id`, `monto_centimos` (> 0), `metodo` (`metodo_pago`, nunca `efectivo`), `numero_operacion?` (máx. 60), `imagen_ruta` (única), `estado` (`estado_comprobante`), `motivo_rechazo?`, `pago_id?`, `enviado_por?`, `revisado_por?`, `revisado_en?` |

Reglas:
- La bodega avisa de un pago hecho por Yape/Plin o transferencia; el efectivo no lleva
  comprobante (lo cobra y registra el distribuidor). El aviso no mueve el saldo: baja recién
  cuando el distribuidor lo aprueba, que es lo mismo que registrar el pago.
- Se puede enviar mientras el pedido tenga saldo y no esté `cancelado`, sea al contado o a
  crédito, por el saldo entero o por una parte. Es aparte del comprobante que `crear_pedido`
  exige al pedir al contado con Yape/Plin o transferencia (migración 10), que entra solo a esta
  misma revisión (regla siguiente).
- **Comprobante adjunto al pedir.** Cuando `crear_pedido` guarda `pedidos.comprobante_ruta`, el
  trigger `pedidos_comprobante_al_pedir` crea un comprobante `pendiente` por el total del
  pedido, con su `metodo_pago`, esa ruta como `imagen_ruta` y quien creó el pedido como
  `enviado_por`. Solo si el método es `billetera_digital` o `transferencia` y el total es mayor
  a 0 (en efectivo no hay nada que revisar). Repetir `crear_pedido` con la misma clave no crea
  otro. Mientras esté `pendiente` la bodega no envía otro aviso; si el distribuidor lo rechaza,
  puede avisar de nuevo con `enviar_comprobante_pago`.
- Un solo comprobante `pendiente` por pedido (índice único parcial). Tras la respuesta, la bodega
  puede enviar otro.
- Un comprobante nunca se borra ni se edita a mano. `pendiente` → `aprobado` (con `pago_id`) o
  `rechazado` (con `motivo_rechazo`); los dos son finales.
- `monto_centimos` es lo que la bodega dijo haber pagado. Lo cobrado de verdad es el monto del
  pago (`pago_id`), que el distribuidor puede corregir al aprobar.
- Si después se anula ese pago (`anular_pago`), el comprobante sigue `aprobado` (es historia), el
  saldo vuelve y la bodega puede enviar otro.
- Cancelar un pedido no exige resolver su comprobante pendiente (no es un pago). Queda
  `pendiente` y solo se puede rechazar: aprobarlo da `P0006`.

**Fotos (Storage):** el bucket privado `comprobantes` y sus políticas son de la migración 10
(ver "Comprobante de pago" en el módulo 3): rutas `<distribuidor_id>/<cliente_id>/<archivo>`,
se lee con URL firmada (`createSignedUrl`), nadie reemplaza ni borra una foto subida. Las fotos
de estos avisos van a la misma carpeta que las adjuntas al pedir. Una foto sirve una sola vez:
ni para dos comprobantes ni si ya se adjuntó a un pedido.

#### Módulo 5: plataforma

| Tabla | Propósito | Columnas |
|---|---|---|
| `planes` ✎ | Oferta comercial (sin `distribuidor_id`) | `codigo` (único, no vacío), `nombre`, `precio_mensual_centimos` (≥ 0), `moneda` (def. `PEN`), `limites` (jsonb objeto, def. `{}`), `activo` |
| `suscripciones` ✎ | Plan de un distribuidor en un periodo | `distribuidor_id`, `plan_id`, `estado`, `periodo_inicio`, `periodo_fin` (`date`, fin ≥ inicio), `proveedor_pago?`, `referencia_externa?` |
| `pagos_suscripcion` | Pago de un periodo; nunca se edita ni se borra | `distribuidor_id`, `suscripcion_id`, `monto_centimos` (> 0), `metodo` (texto no vacío), `periodo_inicio`, `periodo_fin`, `registrado_por?`, `referencia_externa?`, `nota?` |

Reglas:
- A lo sumo una suscripción vigente (`prueba` o `activa`) por distribuidor: índice único parcial
  `suscripciones_vigente_unica`.
- `limites` guarda topes, por ejemplo `{"max_clientes": 50, "max_productos": 200, "max_usuarios": 3}`.
  Solo se guardan; no se hacen cumplir.
- `proveedor_pago` y `referencia_externa` quedan nulos por ahora (para una pasarela futura).
- El estado de la suscripción y el del distribuidor son independientes: pagar no reactiva un
  distribuidor suspendido, y no hay suspensión automática por vencimiento.

### Funciones auxiliares (esquema `privado`)

| Función | Devuelve | Notas |
|---|---|---|
| `es_super_admin()` | `true` si el perfil actual es Super Admin | definer; en políticas |
| `es_miembro(p_distribuidor uuid)` | `true` si tiene membresía activa (y bodega activa si es cliente) | definer; en políticas |
| `tiene_rol(p_distribuidor uuid, p_roles rol_membresia[])` | `true` si su membresía activa tiene un rol de la lista | definer; en políticas |
| `mi_cliente_en(p_distribuidor uuid)` | id de su bodega activa en ese distribuidor, o nulo | definer; en políticas |
| `comparte_distribuidor_como_personal(p_perfil uuid)` | `true` si quien llama es personal activo de un distribuidor donde `p_perfil` tiene membresía | definer; en políticas de `perfiles` |
| `mi_lista_en(p_distribuidor uuid)` | lista de precios **activa** de su bodega, o nulo | definer; en políticas |
| `producto_visible(p_producto uuid)` | `true` si el producto está activo y su categoría (si tiene) también | definer; en políticas (migración 6) |
| `presentacion_visible(p_presentacion uuid)` | `true` si la presentación está activa y su producto es visible | definer; en políticas (migración 6) |
| `uuid_o_nulo(p_texto text)` | el texto como `uuid`, o nulo si no tiene forma de uuid | en políticas de Storage y en `crear_pedido` |
| `otros_admin_activos(p_distribuidor uuid, p_excluir uuid)` | cuántos admin activos quedan sin contar una membresía | interna (regla del último admin) |
| `generar_codigo_invitacion()` | código de 8 caracteres | interna; ver `crear_invitacion` |
| `precio_para(p_presentacion uuid, p_cliente uuid, p_cantidad integer)` | precio unitario en céntimos (regla de precio, sección 3) | interna |
| `aplicar_movimiento_stock(...)` | aplica deltas de stock y registra el movimiento | interna |
| `ve_pedido(p_distribuidor uuid, p_cliente uuid, p_repartidor uuid)` | `true` si quien llama puede ver ese pedido (misma regla que la política de `pedidos`, sin el Super Admin) | interna |
| `validar_cancelacion(p_pedido uuid)` | nada; lanza `P0006` si el pedido tiene pagos sin anular | interna (el módulo 4 la redefine) |
| `estado_pago_segun(p_saldo bigint, p_total bigint)` | `estado_pago` según el saldo | interna |

Triggers: `tg_actualizado_en()`, `tg_crear_perfil()` y `tg_sincronizar_telefono()` (definer,
sobre `auth.users`) y `tg_clientes_negocio_protege_campos()`.

Todas tienen `search_path = ''` y `execute` revocado a `public` y `anon`. `authenticated` solo puede
ejecutar las marcadas "en políticas"; las internas solo las llaman funciones `security definer`.
La seguridad se valida contra `membresias`, no contra el token: una bodega que canjea un código ve el
catálogo al instante, sin cerrar sesión.

`public.rls_auto_enable()` no es nuestra: la crea Supabase (security definer, la usa un event
trigger) y no existe en el Postgres local ni en CI. La migración 6, si existe, le revoca `execute`
a `public`, `anon` y `authenticated` (aviso del asesor de seguridad); no la borra ni la modifica.

### Matriz de permisos (RLS y grants)

Las columnas Admin, Vendedor, Repartidor y Cliente aplican solo dentro del distribuidor donde la
persona tiene membresía activa (ver la regla de bodega activa arriba). "Funciones" = solo mediante
las funciones de la sección 3.

| Tabla | Admin | Vendedor | Repartidor | Cliente | Super Admin |
|---|---|---|---|---|---|
| `distribuidores` | lee; edita `nombre`, `telefono`, `config_tema` | lee | lee | lee | lee todos; `estado` por funciones |
| `perfiles` | lee el suyo y los de las personas con membresía en su distribuidor | igual que admin | igual que admin | lee el suyo y el del repartidor asignado a sus pedidos | lee todos |
| (todos) `perfiles` | cada persona edita solo su `nombre` | | | | |
| `membresias` | lee todas; estado, rol y bodega por funciones | lee todas | lee la suya | lee la suya | lee todas |
| `clientes_negocio` | lee, crea y edita (con lista y crédito); sin `delete` | lee, crea y edita, sin lista ni crédito | lee las de sus pedidos asignados | lee la suya; completa documento, dirección, referencia y teléfono con `completar_datos_negocio` | lee todas |
| `invitaciones` | lee todas; crea y revoca por funciones | lee, crea y revoca las de rol `cliente` | no | no | lee todas; crea y revoca en cualquiera |
| `categorias`, `productos`, `presentaciones` | lee todo; crea y edita por columnas (sin stock, sin `delete`) | lee todo | lee solo lo visible (sección 2, catálogo) | lee solo lo visible (sección 2, catálogo) | lee todo |
| `precios_volumen` | lee; crea, edita y borra | lee | lee los de presentaciones visibles | lee los de presentaciones visibles | lee |
| `listas_precios` | lee; crea y edita | lee | no | lee su lista si está activa | lee |
| `precios_lista` | lee; crea, edita y borra | lee | no | lee los de su lista si está activa, de presentaciones visibles | lee |
| `movimientos_stock` | lee; escribe por funciones | lee | no | no | lee |
| `pedidos`, `pedido_items`, `pedido_eventos` | lee todos; escribe por funciones | lee todos; escribe por funciones | lee los asignados a él mientras sea repartidor activo | lee los de su bodega | lee todos |
| `pagos` | lee todos; registra y anula por funciones | lee todos; registra por funciones | lee y registra los de sus pedidos asignados | lee los de su bodega | lee todos |
| `comprobantes_pago` | lee todos; aprueba y rechaza por funciones | igual que admin | no | lee los de su bodega; envía por funciones | no |
| `suscripciones`, `pagos_suscripcion` | lee las suyas | no | no | no | lee todas; escribe por funciones |
| `planes` | lee | lee | lee | lee | lee, crea y edita |
| `dispositivos_push` | cada persona lee y borra solo los suyos; registra con `registrar_dispositivo` y quita con `quitar_dispositivo` | | | | |
| `intentos_canje`, `intentos_consulta`, `contadores_pedido` | sin acceso para nadie | | | | |
| `direcciones_entrega` | lee las de su distribuidor | lee las de su distribuidor | no | lee, crea, edita y borra las de su bodega | lee todas |
| `notificaciones` | cada persona lee solo las suyas; las marca con `marcar_notificaciones_leidas` | | | | |
| Storage `catalogo` | sube, reemplaza y borra en `<su distribuidor_id>/` | lectura pública por URL | | | |
| Storage `avatares` | cada persona sube, reemplaza y borra en `<su perfil_id>/`; lectura pública por URL | | | | |
| Storage `comprobantes` (privado) | lee los de su distribuidor | lee los de su distribuidor | no | sube y lee los de `<distribuidor_id>/<su bodega>/`; no reemplaza ni borra | lee todos |

Grants por columna (lo que la API acepta en `insert` / `update`; lo demás falla con `42501`):

| Tabla | `insert` | `update` |
|---|---|---|
| `distribuidores` | — | `nombre`, `telefono`, `config_tema` |
| `perfiles` | — | `nombre`, `avatar_ruta` |
| `clientes_negocio` | todas | todas (el trigger protege `id`, `distribuidor_id`, lista y crédito) |
| `direcciones_entrega` | `distribuidor_id`, `cliente_negocio_id`, `etiqueta`, `direccion`, `referencia` (el `id` lo pone la base) | `etiqueta`, `direccion`, `referencia` |
| `categorias` | `id`, `distribuidor_id`, `nombre`, `orden`, `activo`, `imagen_url` | `nombre`, `orden`, `activo`, `imagen_url` |
| `productos` | `id`, `distribuidor_id`, `categoria_id`, `nombre`, `descripcion`, `marca`, `sku`, `imagen_url`, `unidad_base`, `activo`, `acepta_credito` | las mismas salvo `id` y `distribuidor_id` |
| `presentaciones` | `id`, `distribuidor_id`, `producto_id`, `nombre`, `factor`, `precio_base_centimos`, `orden`, `activo` | `nombre`, `factor`, `precio_base_centimos`, `orden`, `activo` |
| `precios_volumen` | `id`, `distribuidor_id`, `presentacion_id`, `cantidad_minima`, `precio_centimos` | `cantidad_minima`, `precio_centimos` |
| `listas_precios` | `id`, `distribuidor_id`, `nombre`, `activo` | `nombre`, `activo` |
| `precios_lista` | `id`, `distribuidor_id`, `lista_precios_id`, `presentacion_id`, `precio_centimos` | `precio_centimos` |
| `planes` | `id`, `codigo`, `nombre`, `precio_mensual_centimos`, `moneda`, `limites`, `activo` | las mismas salvo `id` |

El resto de las tablas es de solo lectura para `authenticated`. Un `update` que la política no
permite no da error: no cambia ninguna fila.

---

## 3. Funciones públicas

Todas son `security definer`, verifican `auth.uid()` y la membresía en su cuerpo, y solo las
ejecuta `authenticated` (`anon` recibe `permission denied`). Sin sesión, todas lanzan `42501`.
**Única excepción:** `consultar_invitacion`, que también ejecuta `anon` y funciona sin sesión.
Los parámetros con valor por defecto van al final: **la app los pasa por nombre**
(`supabase.rpc('crear_pedido', params: {...})`).

### Códigos de error

| SQLSTATE | Significado |
|---|---|
| `42501` | Sin sesión, sin permiso, o recurso de otro distribuidor (bodega ajena) |
| `22023` | Parámetro inválido o mal formado |
| `23505` | Valor repetido (slug de distribuidor). También puede salir, en vez de `P0006`, si dos pagos de suscripción del mismo distribuidor se registran en el mismo instante |
| `P0001` | Stock insuficiente (o un ajuste que deja el físico por debajo del comprometido) |
| `P0002` | No existe, o quien llama no puede verlo (pedido, pago, presentación, suscripción, distribuidor) |
| `P0003` | Distribuidor que no está en `prueba` ni `activo`, o bodega inactiva en un pedido que admin o vendedor crean a su nombre (un cliente con la bodega inactiva recibe `42501`: su membresía ya no cuenta) |
| `P0004` | Crédito no habilitado, producto que solo se vende al contado, límite excedido o deuda vencida |
| `P0005` | Demasiados intentos: de canje en `canjear_invitacion` (por cuenta) o de consulta en `consultar_invitacion` (por dirección de red). Solo esas dos |
| `P0006` | Operación no válida para el estado actual: transición de pedido inválida, pago sobre pedido cancelado, pago ya anulado, cancelar con pagos activos, revocar una invitación usada, dejar a un distribuidor sin admin activo, pagar una suscripción cancelada o que dejaría dos vigentes |
| `P0007` | Comprobante de pago: falta, no es un archivo de la carpeta de la bodega o ya se usó en otro pedido (`crear_pedido`, migración 10) |
| `P0008` | La dirección de entrega elegida no existe o no es de la bodega (`crear_pedido`, migración 10) |

> **Ojo con `P0004`:** coincide con el SQLSTATE de `assert_failure` de PL/pgSQL. Un bloque
> `exception when others` **no** lo captura; hay que nombrarlo (`when others or assert_failure`).
> Desde la app llega como cualquier otro error de Postgres, con `code = 'P0004'`.

Los mensajes están en español y pueden cambiar; la app decide por el código, no por el texto.

### Módulo 1: identidad y acceso

**`crear_invitacion(p_distribuidor_id uuid, p_rol rol_membresia, p_cliente_negocio_id uuid default null, p_dias_vigencia integer default 7) returns invitaciones`**
- Quién: admin (cualquier rol), vendedor (solo rol `cliente`), Super Admin (cualquier distribuidor).
- Genera el código (8 caracteres del alfabeto `ABCDEFGHJKMNPQRSTUVWXYZ23456789`, sin `0`, `O`, `1`,
  `I`, `L`), con `vence_en = now() + p_dias_vigencia días`. Devuelve la fila creada.
- Errores: `42501` sin permiso o bodega de otro distribuidor; `22023` rol nulo, vigencia nula o < 1,
  bodega ausente con rol `cliente` o presente con otro rol; `23503` (solo Super Admin, rol distinto
  de `cliente`) `p_distribuidor_id` inexistente.

**`revocar_invitacion(p_invitacion_id uuid) returns void`**
- Quién: los mismos que pueden crearla. Revocar dos veces no hace nada.
- Errores: `42501` inexistente o sin permiso; `P0006` ya usada.

**`canjear_invitacion(p_codigo text) returns uuid`**
- Quién: cualquier persona con sesión. Normaliza el código (`upper(trim(...))`).
- Si sirve, crea la membresía, marca la invitación usada y devuelve el id de la membresía.
- **Si no sirve devuelve `null`, sin error**: código inexistente, usado, revocado, vencido, bodega
  inactiva, o la persona ya tiene membresía (activa o suspendida) en ese distribuidor. Así el
  intento queda registrado y el freno funciona.
- Freno: con 5 intentos fallidos en 15 minutos, la cuenta queda frenada hasta que salga de la
  ventana. Los canjes de una misma cuenta se serializan.
- Errores: solo `42501` (sin sesión) y `P0005` (frenada).

**`consultar_invitacion(p_codigo text) returns jsonb`**
- Quién: **cualquiera, también sin sesión** (`anon` y `authenticated`). Es la única función del
  esquema que ejecuta `anon`. Normaliza el código (`upper(trim(...))`). No lo canjea.
- Si el código es canjeable (mismas condiciones que `canjear_invitacion`) devuelve:

  ```json
  {
    "distribuidor_id": "<uuid>",
    "distribuidor_nombre": "<config_tema.nombre si no está vacío; si no, distribuidores.nombre>",
    "rol": "cliente",
    "negocio": {
      "nombre_negocio": "...", "documento": null, "direccion": "...",
      "referencia": null, "telefono": null
    }
  }
  ```

  `negocio` es `null` si la invitación no es de rol `cliente`.
- **Si no sirve devuelve `null`, sin error**: inexistente, usado, revocado, vencido o de bodega
  inactiva. Los cinco casos son indistinguibles. No mira si quien llama ya es miembro.
- Freno por dirección de red. La dirección sale de las cabeceras de la petición, en este orden:
  1. `cf-connecting-ip`, si no está vacía tras `trim` (la fija el borde de Cloudflare, delante de
     Supabase, y sobreescribe la que mande el cliente);
  2. si no, el **último** elemento de `x-forwarded-for`, con `trim` (el que agrega el proxy de
     confianza; el primero lo elige el cliente y no se usa);
  3. si no, `desconocida` (también si las cabeceras faltan o no son JSON).

  Se trata como texto no confiable y se guarda cortada a 64 caracteres. Con 5 consultas fallidas
  en 15 minutos desde esa dirección, las siguientes lanzan `P0005` (también con un código válido)
  hasta que salgan de la ventana. Las consultas de una misma dirección se serializan, y cada una
  borra los intentos de su dirección con más de 1 día.
- Errores: solo `P0005` (frenada).

**`completar_datos_negocio(p_distribuidor_id uuid, p_documento text default null, p_direccion text default null, p_referencia text default null, p_telefono text default null) returns void`**
- Quién: cliente activo del distribuidor (persona con membresía `cliente` activa y bodega
  activa). Actualiza **su** bodega en ese distribuidor.
- Cada parámetro se limpia con `trim`; uno nulo o vacío no cambia su columna. `documento` solo se
  escribe si estaba nulo o vacío: si ya tiene valor se ignora, sin error.
- Nunca toca `nombre_negocio`, `lista_precios_id`, las columnas de crédito ni `activo`.
- Errores: `42501` sin sesión o si no es cliente activo de ese distribuidor; `22023` tras limpiar,
  `documento` o `telefono` de más de 20 caracteres, o `direccion` o `referencia` de más de 200.

**`cambiar_estado_membresia(p_membresia_id uuid, p_estado estado_membresia) returns void`**
- Quién: admin del distribuidor de la membresía (cualquier rol, también clientes).
- Errores: `42501` inexistente o sin permiso; `22023` estado nulo; `P0006` dejaría al distribuidor
  sin admin activo.

**`cambiar_rol_membresia(p_membresia_id uuid, p_rol rol_membresia) returns void`**
- Quién: admin del distribuidor. Solo entre `admin`, `vendedor` y `repartidor`: personal no pasa a
  cliente ni al revés.
- Errores: `42501` inexistente o sin permiso; `22023` rol nulo o fuera de personal; `P0006` dejaría
  al distribuidor sin admin activo.

**`cambiar_bodega_membresia(p_membresia_id uuid, p_cliente_negocio_id uuid) returns void`**
- Quién: admin del distribuidor. Mueve una membresía de rol `cliente` a otra bodega (por ejemplo,
  para corregir una invitación hecha con la bodega equivocada). La bodega destino debe ser del
  mismo distribuidor y estar activa.
- Errores: `42501` inexistente o sin permiso; `22023` bodega nula, membresía que no es de cliente,
  o bodega de otro distribuidor o inactiva.

**`registrar_dispositivo(p_token text, p_plataforma text) returns void`**
- Quién: cualquier persona con sesión. Guarda el token a su nombre; si el token ya existía (otra
  cuenta en el mismo dispositivo), lo reasigna.
- Errores: `22023` token vacío o plataforma distinta de `android`, `ios`, `web`.

**`quitar_dispositivo(p_token text) returns integer`** (migración 12)
- Quién: cualquier persona con sesión. Borra de `dispositivos_push` el token si es suyo (sin
  espacios sobrantes) y devuelve cuántos borró: 0 si no existe, es nulo o es de otra persona.
  La app lo llama al cerrar sesión, para que el teléfono deje de recibir los avisos de esa
  cuenta.
- Errores: `42501` sin sesión.

**`marcar_notificaciones_leidas(p_distribuidor_id uuid, p_ids uuid[] default null) returns integer`** (migración 10)
- Quién: cualquier persona con sesión, sobre sus propias notificaciones de ese distribuidor.
  Marca como leídas (`leida_en = now()`) las que estén sin leer: todas, o solo las de `p_ids`.
  Devuelve cuántas cambió (0 si ya estaban leídas o no son suyas).

**`usuarios_de_mi_negocio(p_distribuidor_id uuid) returns table (perfil_id uuid, nombre text, telefono text, avatar_ruta text, estado estado_membresia, desde timestamptz)`** (migración 10)
- Quién: una persona con membresía de cliente activa (y bodega activa) en ese distribuidor.
  Devuelve las personas con membresía de cliente en **su** bodega, activas y suspendidas, de la
  más antigua a la más nueva (`desde` = cuándo se creó la membresía). Existe porque la RLS de
  `perfiles` y `membresias` no deja a un cliente leer a sus compañeros.
- Para sumar a otra persona, el distribuidor crea una invitación de rol `cliente` para esa bodega
  (`crear_invitacion`); la bodega no invita por su cuenta.
- Errores: `42501` sin sesión o sin bodega en ese distribuidor (admin, vendedor y repartidor
  incluidos).

### Módulo 2: catálogo e inventario

**`registrar_movimiento_stock(p_producto_id uuid, p_tipo tipo_movimiento_stock, p_cantidad integer, p_nota text default null) returns void`**
- Quién: admin del distribuidor del producto.
- `ingreso`: `p_cantidad > 0`, suma al físico. `ajuste`: diferencia con signo, distinta de 0.
  Registra el movimiento con `hecho_por` = quien llama.
- Errores: `42501` producto inexistente o sin permiso; `22023` otro tipo o cantidad inválida, o un
  físico resultante mayor al máximo de `integer`; `P0001` el físico quedaría por debajo del
  comprometido.

### Módulo 3: pedidos

**`crear_pedido(p_distribuidor_id uuid, p_items jsonb, p_clave_idempotencia uuid, p_despacho despacho_pedido, p_condicion_pago condicion_pago, p_cliente_id uuid default null, p_metodo_pago metodo_pago default null, p_nota text default null, p_direccion_entrega_id uuid default null, p_comprobante_ruta text default null) returns uuid`**

- Desde la migración 10 tiene dos parámetros más, opcionales y al final (la firma anterior ya no
  existe; las llamadas por nombre que no los envían siguen funcionando).
- `p_despacho` y `p_condicion_pago` son **obligatorios** (sin valor por defecto): una llamada que
  omite alguno no encuentra la función (`42883`; por la Data API, error de función inexistente).
  Pasarlos explícitamente en `null` da `22023`.
- Máximo **200 presentaciones distintas** por pedido (después de sumar las repetidas).

- `p_items = [{"presentacion_id": "<uuid>", "cantidad": <entero>}, ...]`. Varias entradas de la
  misma presentación se suman en una línea.
- Quién:
  - **Cliente:** la bodega es la de su membresía; `p_cliente_id` nulo o igual a la suya.
  - **Admin o vendedor:** `p_cliente_id` obligatorio y de ese distribuidor (pedido a nombre de la
    bodega). Precios, lista y crédito se aplican según la bodega, no según quién llama.
  - Nadie más (el repartidor no crea pedidos).
- En una transacción:
  1. Verifica permiso y bodega. Un cliente cuya bodega está inactiva recibe `42501`: su membresía
     ya no cuenta, así que no es cliente de ese distribuidor. Bloquea la fila de la bodega
     (serializa sus pedidos) y, con el bloqueo obtenido, vuelve a verificar el permiso: si quien
     llama perdió su membresía o su rol mientras esperaba, recibe `42501`.
  2. Rechaza con `P0003` si el distribuidor no está en `prueba` ni `activo`, o si la bodega está
     inactiva (esto último solo llega en pedidos que admin o vendedor crean a su nombre).
  3. **Idempotencia:** si la bodega ya tiene un pedido con esa clave, devuelve su id sin revisar los
     ítems ni crear otro. La app genera la clave una vez por intento de compra y la reutiliza en los
     reintentos.
  3b. Dirección: con `p_direccion_entrega_id`, debe ser una dirección de esa bodega (`P0008` si
     no) y su texto es la `direccion_entrega` del pedido; sin él, la del negocio.
  4. Valida la forma de `p_items` y bloquea los productos involucrados por id ascendente.
  5. Valida que cada presentación exista, sea de ese distribuidor y esté activa, igual que su
     producto.
  6. Por línea: unidades base = `cantidad × factor`, contra el disponible (acumulando lo reservado
     por otras presentaciones del mismo producto); precio según la regla de abajo.
  7. Si es a crédito, aplica las reglas de crédito.
  7b. Comprobante (regla de abajo).
  8. Asigna el `numero`, crea el pedido en `recibido` con `saldo_pendiente_centimos = total` y
     `estado_pago = pendiente` (`pagado` si el total es 0), sus líneas, un movimiento `reserva`
     por línea (sube el comprometido) y el primer evento.
- Devuelve el id del pedido. Si algo falla, se revierte todo.
- Errores: `42501` sin permiso o bodega ajena (también un cliente cuya bodega está inactiva, o
  quien pierde el permiso mientras espera el bloqueo); `22023` clave, despacho o condición en
  `null`, admin o vendedor sin `p_cliente_id`, ítems que no son un arreglo no vacío de
  `{presentacion_id, cantidad}`, cantidad no entera, ≤ 0 o mayor al máximo de `integer`, más de
  200 presentaciones distintas;
  `P0002` presentación inexistente, inactiva (o su producto, o la categoría de su producto;
  un producto sin categoría vale) o de otro distribuidor; `P0001` stock
  insuficiente (el mensaje nombra el producto); `P0003` distribuidor fuera de `prueba`/`activo` o
  bodega inactiva en un pedido a su nombre (admin o vendedor); `P0004` crédito no habilitado, producto que solo se vende al contado
  (el mensaje lo nombra: `<producto> solo se vende al contado`), límite excedido o deuda vencida;
  `P0007` comprobante faltante, inválido o ya usado; `P0008` dirección de entrega inexistente o de
  otra bodega.
- Notas:
  - Lee el estado del distribuidor **sin bloquear su fila**: una suspensión confirmada en el mismo
    instante puede dejar pasar un pedido.
  - El estado del distribuidor y de la bodega se revisan antes de la idempotencia: un reintento con
    el distribuidor ya suspendido recibe `P0003` aunque el pedido exista.
  - Un pedido de total 0 (presentaciones a precio 0) nace con `estado_pago = pagado` y saldo 0:
    no hay nada que cobrar (`registrar_pago` rechaza todo monto por superar el saldo).

**Comprobante de pago** (migración 10):
- Es **obligatorio** cuando se cumplen las cuatro: quien pide es la **bodega** (rol cliente), la
  condición es `contado`, `p_metodo_pago` es `billetera_digital` o `transferencia`, y el total es
  mayor a 0. Sin él: `P0007` (`Falta el comprobante de pago`).
- No se exige en `efectivo` (se paga al recibir), ni a **crédito** (el pedido se envía directo; si
  llega un comprobante, no se guarda), ni cuando admin o vendedor crean el pedido a nombre de la
  bodega.
- Si viene (al contado), debe ser un archivo ya subido al bucket `comprobantes` dentro de
  `<p_distribuidor_id>/<bodega>/` y no estar en otro pedido; si no, `P0007`. Una ruta en blanco
  cuenta como ausente.
- Flujo de la app: sube la foto, llama a `crear_pedido` con la ruta. Un intento rechazado (por
  stock, por ejemplo) no gasta el comprobante: se puede reenviar con la misma ruta.

**Regla de precio** (por línea, `privado.precio_para`):
1. Precio de partida: el de `precios_lista` si la bodega tiene una lista **activa** y la
   presentación tiene precio en ella; si no, `precio_base_centimos`.
2. Precio por volumen: el de mayor `cantidad_minima` que no supere la cantidad de la línea, si existe.
3. Se cobra **el menor** de los dos. Un descuento por volumen nunca perjudica a un cliente con lista.

**Reglas de crédito** (solo con `p_condicion_pago = 'credito'`, con la bodega bloqueada):
- La bodega debe tener `credito_habilitado`.
- Desde la migración 9: todos los productos del pedido deben tener `acepta_credito = true`. Si
  alguno no, se rechaza nombrando uno (el primero por nombre). Vale también para los pedidos que
  admin o vendedor crean a nombre de la bodega. Al contado ese producto se pide sin restricción, y
  los pedidos a crédito anteriores al cambio no se tocan. `acepta_credito` lo escribe solo el admin
  (políticas de `productos`) y lo leen todos los que leen el producto.
- Si tiene un pedido a crédito no cancelado con saldo > 0 y `vence_en` anterior a hoy (fecha en la
  zona horaria del distribuidor), se rechaza.
- Deuda actual = suma de `saldo_pendiente_centimos` de sus pedidos a crédito no cancelados
  (entregados o no). Deuda actual + total del pedido nuevo no puede superar
  `limite_credito_centimos`.
- El pedido guarda `plazo_credito_dias` de la bodega; al entregarlo, `vence_en` = fecha de entrega +
  ese plazo.
- Solo el admin cambia las condiciones de crédito de una bodega. Anular un pago (que sube la deuda)
  bloquea la bodega, así que no hay carrera con un pedido nuevo.

**`cambiar_estado_pedido(p_pedido_id uuid, p_estado estado_pedido, p_nota text default null) returns void`**
- Quién y qué transiciones: sección 4. Cada cambio inserta un evento con la nota.
- `entregado`: movimiento `salida` por línea (baja físico y comprometido), `entregado_en = now()` y,
  si es a crédito, `vence_en`. `cancelado`: exige nota (se guarda en `motivo_cancelacion`),
  rechaza si hay pagos sin anular, y registra un movimiento `liberacion` por línea (baja el
  comprometido).
- Entregar no exige que el pedido esté pagado: queda `entregado` con su `estado_pago`.
- Errores: `P0002` pedido inexistente o que quien llama no puede ver; `22023` estado nulo o
  cancelación sin nota; `P0006` transición no válida o cancelar con pagos activos; `42501` rol sin
  permiso para esa transición.

**`asignar_repartidor(p_pedido_id uuid, p_repartidor_id uuid) returns void`**
- Quién: admin o vendedor. `p_repartidor_id` nulo desasigna. Solo pedidos de `reparto` no
  finales; el repartidor debe tener membresía activa de rol `repartidor` en ese distribuidor.
- Errores: `P0002` pedido inexistente o que no puede ver; `42501` sin rol de admin o vendedor;
  `22023` pedido de recojo o persona que no es repartidor activo; `P0006` pedido entregado o
  cancelado.

### Módulo 4: cobros

**`registrar_pago(p_pedido_id uuid, p_monto_centimos bigint, p_metodo metodo_pago, p_referencia text default null, p_nota text default null) returns uuid`**
- Quién: admin, vendedor o el repartidor asignado (si sigue siendo repartidor activo). La bodega no.
- Acepta pagos en cualquier estado salvo `cancelado` (también antes de entregar). Baja el saldo y
  recalcula `estado_pago`. Devuelve el id del pago.
- Errores: `42501` rol sin permiso para cobrar; `P0002` pedido inexistente o que no puede ver;
  `P0006` pedido cancelado; `22023` método nulo, o monto nulo, ≤ 0 o mayor al saldo.

**`anular_pago(p_pago_id uuid, p_nota text) returns void`**
- Quién: solo admin. Marca el pago anulado (ver módulo 4), devuelve el monto al saldo y recalcula
  `estado_pago`.
- Errores: `P0002` pago inexistente o de un pedido que no puede ver; `42501` no es admin; `22023`
  nota nula o vacía; `P0006` ya anulado.

**`enviar_comprobante_pago(p_pedido_id uuid, p_monto_centimos bigint, p_metodo metodo_pago, p_imagen_ruta text, p_numero_operacion text default null) returns uuid`** (migración 11)
- Quién: un cliente activo de la bodega del pedido. Nadie más (admin, vendedor y repartidor
  registran el pago con `registrar_pago`).
- Antes hay que subir la foto al bucket `comprobantes`, a
  `<distribuidor_id>/<cliente_id>/<archivo>`; `p_imagen_ruta` es esa ruta. Crea el comprobante
  `pendiente` y devuelve su id. No toca el pedido. Recorta los espacios de `p_numero_operacion`.
- Errores: `42501` quien llama ve el pedido pero no es de su bodega; `P0002` pedido inexistente o
  que no puede ver; `P0006` pedido cancelado, ya pagado (saldo 0) o con un comprobante en
  revisión; `22023` método nulo o `efectivo`, monto nulo, ≤ 0 o mayor al saldo, número de
  operación de más de 60 caracteres, o foto fuera de la carpeta de su bodega, que no existe en
  el bucket o que ya se usó en otro comprobante o al crear un pedido ("Comprobante inválido").

**`aprobar_comprobante_pago(p_comprobante_id uuid, p_monto_centimos bigint default null) returns uuid`** (migración 11)
- Quién: admin o vendedor del distribuidor.
- Registra el pago con `registrar_pago` (método y número de operación del comprobante como
  `referencia`, nota "Comprobante enviado por la bodega", `registrado_por` quien aprueba), baja
  el saldo y deja el comprobante `aprobado` con ese `pago_id`. `p_monto_centimos` corrige el
  monto; nulo usa el del comprobante. Devuelve el id del pago.
- Errores: `P0002` comprobante inexistente o de otro distribuidor; `42501` lo ve pero no es admin
  ni vendedor (la bodega); `P0006` comprobante ya revisado o pedido cancelado; `22023` monto ≤ 0
  o mayor al saldo. Si falla, el comprobante sigue `pendiente`.

**`rechazar_comprobante_pago(p_comprobante_id uuid, p_motivo text) returns void`** (migración 11)
- Quién: admin o vendedor del distribuidor. Deja el comprobante `rechazado` con el motivo (sin
  espacios sobrantes), que la bodega lee. No toca el pedido ni el saldo.
- Errores: `P0002` comprobante inexistente o de otro distribuidor; `42501` lo ve pero no es admin
  ni vendedor; `22023` motivo nulo o vacío; `P0006` comprobante ya revisado.

### Módulo 5: plataforma (solo Super Admin)

**`crear_distribuidor(p_nombre text, p_slug text, p_rubro text, p_plan_codigo text, p_documento text default null, p_telefono text default null) returns jsonb`**
- Crea el distribuidor en `prueba`, su suscripción en `prueba` por 30 días desde hoy y una invitación
  de rol `admin` vigente 7 días a nombre del Super Admin. Quien la canjea es el primer admin.
- El slug se guarda sin espacios y en minúsculas, y debe cumplir `^[a-z0-9]+(-[a-z0-9]+)*$`
  (por ejemplo `licores-del-norte`).
- Devuelve `{"distribuidor_id": "<uuid>", "invitacion_codigo": "<código>"}`.
- Errores: `42501` no es Super Admin; `22023` nombre vacío, slug vacío o sin esa forma, o plan
  inexistente o inactivo; `23505` slug repetido (sin importar mayúsculas).

**`cambiar_estado_distribuidor(p_distribuidor_id uuid, p_estado estado_distribuidor) returns void`**
- Única vía para cambiar `distribuidores.estado` (suspender, reactivar, cancelar). Suspendido o
  cancelado: `crear_pedido` rechaza pedidos nuevos (`P0003`); lo demás sigue igual (los pedidos en
  curso se terminan y se cobran).
- Errores: `42501` no es Super Admin; `22023` estado nulo; `P0002` distribuidor inexistente.

**`registrar_pago_suscripcion(p_suscripcion_id uuid, p_monto_centimos bigint, p_metodo text, p_periodo_inicio date, p_periodo_fin date, p_referencia text default null, p_nota text default null) returns uuid`**
- Registra el pago (`p_referencia` va a `referencia_externa`) y deja la suscripción en `activa` con
  ese periodo, también si estaba `vencida`. Una suscripción `cancelada` no se reactiva con un pago.
  No cambia el estado del distribuidor: eso es manual con `cambiar_estado_distribuidor`. Devuelve
  el id del pago.
- Errores: `42501` no es Super Admin; `P0002` suscripción inexistente; `22023` monto nulo o ≤ 0,
  método vacío, periodo nulo o invertido; `P0006` suscripción cancelada, o el distribuidor ya tiene
  otra suscripción vigente (en los dos casos no queda nada registrado).

`planes` se crea y edita con `insert`/`update` directos del Super Admin (no hay función).

---

## 4. Estados del pedido

Enum `EstadoPedido` en Dart (`packages/core/lib/src/models/enums.dart`):

| Estado (BD) | Dart | Significado |
|---|---|---|
| `recibido` | `recibido` | Creado por la bodega o a su nombre |
| `confirmado` | `confirmado` | El distribuidor lo acepta |
| `en_camino` | `enCamino` | Va hacia la bodega (solo despacho `reparto`) |
| `listo_recojo` | `listoRecojo` | Listo para recoger (solo despacho `recojo`) |
| `entregado` | `entregado` | Final. Baja el stock físico |
| `cancelado` | `cancelado` | Final. Libera el stock comprometido |

Transiciones válidas (cualquier otra lanza `P0006`), impuestas por `cambiar_estado_pedido`:

```
recibido     → confirmado | cancelado
confirmado   → en_camino (solo reparto) | listo_recojo (solo recojo) | cancelado
en_camino    → entregado | cancelado
listo_recojo → entregado | cancelado
entregado, cancelado → (finales)
```

| Quién | Qué puede hacer |
|---|---|
| Admin, vendedor | Todas las transiciones |
| Repartidor | `confirmado → en_camino` y `en_camino → entregado`, solo en pedidos asignados a él |
| Cliente | `recibido → cancelado`, solo en pedidos de su bodega |

Cancelar exige nota y que no haya pagos sin anular. Un pedido de `reparto` necesita repartidor
asignado solo para que el repartidor lo mueva; admin y vendedor pueden moverlo sin él.

Otros estados:
- `estado_pago`: `pendiente` (saldo = total), `parcial`, `pagado` (saldo 0). Un pedido de total 0
  nace `pagado`. Después solo lo mueven `registrar_pago` y `anular_pago`.
- `estado_comprobante`: nace `pendiente` (`enviar_comprobante_pago`); pasa una sola vez a
  `aprobado` (`aprobar_comprobante_pago`, que mueve `estado_pago` por medio de `registrar_pago`)
  o a `rechazado` (`rechazar_comprobante_pago`).
- `estado_membresia`: `activa` ↔ `suspendida`, con `cambiar_estado_membresia`. La bodega de una
  membresía de cliente se cambia con `cambiar_bodega_membresia`.
- `estado_distribuidor`: libre entre sus valores, con `cambiar_estado_distribuidor`.
- `estado_suscripcion`: nace `prueba` (`crear_distribuidor`); `registrar_pago_suscripcion` la deja
  `activa`. `vencida` y `cancelada` no las pone ninguna función todavía.

---

## 5. Modelos (Dart, `packages/core`)

Todos son `freezed` + `json_serializable`, con campos en camelCase en Dart y JSON en `snake_case`
(`packages/core/build.yaml`). Cada modelo lleva todas las columnas de su tabla de la sección 2. El
dinero es `int` en céntimos. `toJson()` no es un payload de escritura: las escrituras pasan por las
funciones de la sección 3 o mandan solo las columnas que cambian.

| Modelo | Tabla |
|---|---|
| `Perfil` | `perfiles` |
| `Distribuidor` | `distribuidores` (`nombreVisible`: el nombre del tema si está, si no el legal) |
| `ConfigTema` | JSON `config_tema` de `distribuidores` (sección 6); `marcaDeLaApp` da logo y colores de la app |
| `MarcaApp` | objeto `app` de `config_tema` (sección 6) |
| `Membresia` | `membresias` |
| `Invitacion` | `invitaciones` |
| `ClienteNegocio` | `clientes_negocio` |
| `ListaPrecios` | `listas_precios` |
| `PrecioLista` | `precios_lista` |
| `Categoria` | `categorias` |
| `Producto` | `productos` |
| `Presentacion` | `presentaciones` |
| `PrecioVolumen` | `precios_volumen` |
| `MovimientoStock` | `movimientos_stock` |
| `Pedido` | `pedidos` |
| `PedidoItem` | `pedido_items` |
| `PedidoEvento` | `pedido_eventos` |
| `Pago` | `pagos` |
| `ComprobantePago` | `comprobantes_pago` |
| `Plan` | `planes` |
| `Suscripcion` | `suscripciones` |
| `PagoSuscripcion` | `pagos_suscripcion` |
| `DireccionEntrega` | `direcciones_entrega` (migración 10) |
| `Notificacion` | `notificaciones` (migración 10; `leida`: ya tiene `leidaEn`) |
| `UsuarioNegocio` | una fila de `usuarios_de_mi_negocio` (migración 10) |

Enums (`enums.dart`, con `@JsonValue` del valor de la BD): `EstadoPedido`, `RolMembresia`,
`EstadoMembresia`, `EstadoDistribuidor`, `TipoMovimientoStock`, `DespachoPedido`,
`CondicionPago`, `MetodoPago`, `EstadoPago`, `EstadoSuscripcion`, `EstadoComprobante`.

Se eliminaron `Usuario`, `TipoPresentacion` y `RolUsuario` (el panel ya usa `RolMembresia`,
sección 7).

### Relaciones embebidas

Las relaciones son campos opcionales: solo vienen llenas si la consulta las embebe con el alias
del nombre del campo en `snake_case`.

| Modelo | Campos | `select` |
|---|---|---|
| `Membresia` | `distribuidor`, `clienteNegocio` | `'*, distribuidor:distribuidores(*), cliente_negocio:clientes_negocio(*)'` |
| `Pedido` | `items`, `eventos` | `'*, items:pedido_items(*), eventos:pedido_eventos(*)'` |
| `Producto` | `presentaciones` (con sus `preciosVolumen`) | `'*, presentaciones(*, precios_volumen(*))'` |
| `Presentacion` | `preciosVolumen` | `'*, precios_volumen(*)'` |

---

## 6. JSON de tema (`config_tema`)

Se guarda en `distribuidores.config_tema` (jsonb):

```json
{
  "nombre": "Licores del Norte",
  "logo_url": "https://.../logo.png",
  "color_primario": "#1F3A5F",
  "color_secundario": "#F2A900",
  "app": {
    "logo_url": "https://.../logo-app.png",
    "color_primario": "#C2410C",
    "color_secundario": "#5B21B6"
  }
}
```

- **Marca general o individual.** `logo_url`, `color_primario` y `color_secundario` de arriba son
  la marca general: la del panel y, si no hay `app`, también la de la app de los clientes. Con el
  objeto `app` (modo individual), la app usa ese logo y esos colores y el panel sigue con los de
  arriba. Sin `app` la clave no se escribe. `nombre` es uno solo para los dos. En Dart,
  `ConfigTema.marcaDeLaApp` devuelve la marca que le toca a la app (la de `app` o la general) y
  `esIndividual` dice si están separadas. Los campos de `app` tienen los mismos valores por
  defecto que los de arriba.
- Colores en `#RRGGBB`. `ThemeBuilder.desde()` rechaza otros formatos con `FormatException`.
- `logo_url` puede ser `null`.
- El panel sube el logo al bucket `catalogo` en
  `<distribuidor_id>/marca/logo-<milisegundos>.<png|jpg|webp>` (PNG, JPG o WebP de hasta 2 MB) y
  guarda su URL pública en `logo_url`. Cada logo tiene un nombre nuevo, así la app no muestra una
  copia vieja en caché. El logo de la app va a la misma carpeta. Al guardar, el panel borra los
  logos que ya no usa ni el panel ni la app (al separar las marcas, la app empieza usando el mismo
  archivo que el panel).
- El panel valida `nombre` (hasta 80 caracteres; vacío = se usa `distribuidores.nombre`) y los
  colores en `#RRGGBB` mayúsculas antes de guardar. La BD no revisa el contenido del JSON.
- **Dónde se ven los colores.** `panel_web` se pinta con ellos al entrar a un distribuidor y al
  guardarlos en Configuración → Marca, sin recargar (`temaActivoProvider`): `color_primario` tal
  cual en botones, enlaces y selección, y tonos del mismo matiz para el menú (oscuros) y los
  fondos suaves (claros), calculados en `PaletaPanel`; `color_secundario` en los detalles que
  destacan. Si un color es muy claro o muy oscuro, el panel ajusta solo el tono de lo que va
  encima para que se lea; un color que no es `#RRGGBB` se reemplaza por el del diseño. Los colores
  de estado (éxito, aviso, peligro, información) y los grises no cambian con la marca. Antes de
  entrar a un distribuidor (ingreso, elección de negocio) el panel usa los colores del diseño.
  En modo individual el panel usa siempre la marca de arriba y `app_movil` la de `app`
  (`marcaDeLaApp`), como se describe abajo.

**Cómo lo usa la app móvil** (`apps/app_movil/lib/src/shared/tema_app.dart`):

- El tema de la app sale del `config_tema` del distribuidor con el que se está dentro (viaja
  embebido en la membresía). Sin distribuidor (bienvenida, registro, ingreso) son los colores
  de la app. Al cambiar de distribuidor cambia la marca.
- De los dos colores se derivan los demás (`ColoresMarca`, que se lee con `context.marca`):

  | Color | De dónde sale | Dónde se ve |
  |---|---|---|
  | `primario` | `color_primario` | Botones, opciones elegidas, bordes activos, logo sin imagen |
  | `sobrePrimario` | blanco u oscuro, el de más contraste | Texto e iconos encima del primario |
  | `suave` | el primario al 12 % sobre blanco | Fondos: avatar, tramo de precio elegido, avisos |
  | `texto` | el primario, oscurecido si hace falta para llegar a contraste 4.5 | Texto, iconos y enlaces sobre blanco |
  | `secundario` | `color_secundario` | Insignia del carrito |
  | `sobreSecundario` | blanco u oscuro | El número de esa insignia |

  Así un color claro (un amarillo) no deja botones ni textos ilegibles.
- Los colores de significado fijo no cambian con la marca: rojo de error, verde de éxito, grises.
- Un color que no tenga la forma `#RRGGBB` (el panel lo valida, la BD no) se reemplaza por el de
  la app; no rompe nada. Un `config_tema` vacío (`{}`) usa los valores por defecto del modelo
  `ConfigTema` (`#1F3A5F` y `#F2A900`).
- `logo_url` se muestra en el encabezado del inicio (`LogoDistribuidor`); sin logo, un icono de
  tienda sobre el primario.
- Si el panel tiene una marca y la app otra (objeto `app`, ver arriba), los colores y el logo de
  la app salen de `app`: `ColoresMarca.de` y el inicio leen `ConfigTema.marcaDeLaApp`.
- **Cuándo llegan los cambios del panel:** al abrir la app, al cambiar de distribuidor y al
  deslizar hacia abajo en el inicio (relee las membresías sin vaciar el carrito). No hay
  Realtime sobre `distribuidores`.

---

## 7. Rol del usuario en la app

**El rol ya no está en `app_metadata`.** Una persona puede tener una membresía con un rol distinto
en cada distribuidor, y la BD valida contra la tabla `membresias`, no contra el token.

Tras iniciar sesión, la app:
1. Lee `membresias` con su distribuidor **filtrando por `perfil_id = auth.uid()`**, y se queda
   con las de `estado = 'activa'`. El filtro es obligatorio: la política `membresias_select`
   también devuelve todas las membresías de los distribuidores donde la persona es `admin` o
   `vendedor` (y todas a un super admin). Sin el filtro, el panel podría tomar como propia la
   membresía de otra persona.
2. Si hay varias, la persona elige el distribuidor; la app lo guarda como distribuidor activo.
3. Redirige según el rol de esa membresía (`cliente`, `repartidor`, o `admin`/`vendedor` en el
   panel). Sin membresías útiles, la app móvil muestra una pantalla sin acceso (con reintentar,
   "Tengo un código" para canjear uno y cerrar sesión).

Una membresía de cliente cuya bodega está inactiva sigue en `estado = 'activa'` en `membresias`,
pero **no cuenta**: el distribuidor, el catálogo y los pedidos dejan de ser visibles y
`crear_pedido` lanza `42501`. La app debe tratar un `42501` (o una lectura vacía del distribuidor)
en catálogo o pedidos como "sin acceso a este distribuidor", no como un error genérico.

Estado de cada app:

- **`app_unica`: la que se instala en Android; abre `app_movil` o `panel_web` según la cuenta.** El
  ingreso es el de `app_movil`. Cuando su control de acceso termina de cargar (incluido canjear un
  código de invitación), decide con **todas** las membresías de esa misma lectura, contando solo
  las activas con distribuidor visible:

  | Membresías | Zona |
  |---|---|
  | `admin` o `vendedor` | Panel |
  | `cliente` o `repartidor` | App del cliente |
  | De las dos | La persona elige; vale hasta cerrar sesión |
  | Ninguna | App del cliente (pantalla sin acceso) |

  Al entrar al panel quita el teléfono de los avisos push de la bodega. Al cerrar sesión vuelve al
  ingreso. Cada app sigue aplicando sus propias reglas de acceso; `panel_web` se publica igual en
  la web.
- **`app_movil`: ingreso y registro por invitación.** La app móvil ingresa con **correo y
  contraseña** (`auth.signInWithPassword`), igual que el panel; no hay ingreso por SMS. Quien no
  tiene cuenta entra con el código de su distribuidor:
  1. Consulta el código sin sesión (`consultar_invitacion`) y ve a quién se une.
  2. Completa el formulario: los datos de la bodega llegan como los cargó el distribuidor (el
     nombre es de solo lectura; el RUC o DNI solo se escribe si venía vacío; celular y dirección
     se pueden corregir). Las invitaciones de personal no muestran datos de bodega. El celular
     acepta espacios, guiones, paréntesis y el prefijo `+51`, y se guarda normalizado (9 dígitos);
     si el teléfono que puso el distribuidor no es un celular válido, el campo llega vacío. La
     referencia no está en el formulario y viaja como `null` ("sin cambios").
  3. Crea la cuenta con `auth.signUp(email, password, data: {...})`. En `data` van
     **`nombre`** (el trigger lo copia a `perfiles.nombre`) y
     **`registro_pendiente`**:

     ```json
     {
       "registro_pendiente": {
         "codigo": "AB2CD3E4",
         "distribuidor_id": "<uuid de consultar_invitacion>",
         "documento": null, "direccion": "...", "referencia": null, "telefono": "..."
       }
     }
     ```

     La contraseña solo va a `signUp`: nunca a `user_metadata` ni a los registros.
  4. Si el proyecto exige confirmar el correo, `signUp` no da sesión y la app muestra "Revisa tu
     correo"; la sesión llega al ingresar. Con confirmación, un correo ya registrado no da error:
     Supabase devuelve un usuario sin `identities`, y la app lo trata como "ya existe".
     - Si la persona se registra otra vez con el mismo correo **antes de confirmar**, Supabase
       reenvía el correo de confirmación y **no aplica** la contraseña ni los datos nuevos
       (`data`): valen los del primer registro. Es comportamiento de la plataforma, pendiente de
       comprobar en DEV.
     - `signUp` no pasa `emailRedirectTo`: el enlace de confirmación lleva a la URL del sitio
       configurada en el proyecto de Supabase (Authentication → URL Configuration).
  5. **En cuanto hay sesión** (al crear la cuenta o en cualquier ingreso posterior), antes de leer
     las membresías, la app lee `user_metadata.registro_pendiente` y, si hay:
     canjea el código (`canjear_invitacion`); si hay datos de bodega, llama
     `completar_datos_negocio` con el `distribuidor_id` guardado **aunque el canje devuelva
     `null`** (puede ser el reintento de un canje que el servidor ya confirmó; si no es cliente
     ahí, la BD responde `42501`, que se registra y no impide entrar); y **limpia el pendiente
     vincule o no** (`auth.updateUser(data: {registro_pendiente: null})`): un código que no
     vincula no se reintenta. Si el canje devolvió `null` y, tras leer las membresías, no hay
     ninguna útil en ese distribuidor, se avisa "No pudimos vincular tu código. Pide uno nuevo a
     tu distribuidor." (en la pantalla sin acceso o, si entra a otra zona, como aviso
     emergente). Si el canje no responde (red, `P0005`), el pendiente se conserva y se reintenta
     en la siguiente carga. Si la sesión cambia mientras se canjea, no se completa ni se limpia, y
     si la misma persona vuelve a ingresar cuando ese canje ya respondió, se vuelve a intentar
     (si reingresa mientras el canje anterior sigue sin responder, se omite: caso muy raro, pendiente).
  6. Con sesión, la pantalla de código canjea directamente (para sumar otro distribuidor). Se
     llega a ella también con varias membresías y ninguna elegida.
  7. **Canje al ingresar.** Si el registro responde "Ya existe una cuenta con este correo",
     "Ingresar" lleva a la pantalla de ingreso con el código (y el `distribuidor_id` de la
     invitación) por `extra` de go_router; nunca la contraseña. Antes de `signInWithPassword` el
     control de acceso guarda ese código **solo en memoria**; si el ingreso no da sesión, lo
     descarta (la pantalla lo conserva para el siguiente intento). En cuanto hay sesión, la carga
     lo canjea **una vez** con `canjear_invitacion`, después del registro pendiente si lo hay y
     antes de leer las membresías, aunque la pantalla de ingreso ya no esté montada. Es como un
     registro pendiente sin datos de bodega: no llama `completar_datos_negocio` ni toca
     `user_metadata`. Si el canje no responde, queda en la pantalla de error y "Reintentar" lo
     vuelve a canjear; si se cierra la sesión, se descarta. Si devuelve `null` y no hay ninguna
     membresía útil en ese distribuidor, se avisa "No pudimos vincular este código. Pide uno
     nuevo a tu distribuidor." (en la pantalla sin acceso o, si entra a otra zona, como aviso
     emergente).

  `user_metadata.registro_pendiente` es solo de la app móvil y lo escribe la propia persona: la
  BD sigue validando el código en `canjear_invitacion` y la bodega en `completar_datos_negocio`.
- **`app_movil`: membresías.** Lee las membresías de la persona con
  `select('*, distribuidor:distribuidores(*), cliente_negocio:clientes_negocio(*)')` filtrando por
  `perfil_id`, y se queda con las **membresías útiles**: `estado = 'activa'`, rol `cliente` o
  `repartidor` (`admin` y `vendedor` usan el panel) y distribuidor visible. Ninguna → pantalla
  "Sin acceso en la app" (reintentar, "Tengo un código" y cerrar sesión); una → entra directo; varias → elige en
  `seleccion-distribuidor`. La preferencia se guarda en **`user_metadata.distribuidor_activo`**
  (`auth.updateUser`) y se usa si sigue entre las útiles. Es solo una preferencia: la BD valida la
  membresía en cada consulta. Mientras lee muestra una pantalla de espera; si falla, una de error
  con reintentar y cerrar sesión. Cliente → inicio; repartidor → su zona.
- **`app_movil`: inicio y catálogo de la bodega (solo lectura).** La app no escribe nada en
  estas pantallas.
  - **Catálogo** (lo comparten inicio, catálogo y detalle; se guarda en memoria durante la
    sesión y se recarga al deslizar hacia abajo): `categorias` (`activo = true`), `productos`
    con `select('*, presentaciones(*, precios_volumen(*))')` (`activo = true`) y, si es
    cliente, `precios_lista` sin filtrar por lista (la RLS deja solo la vigente y activa de su
    bodega); todo filtrado por `distribuidor_id`. El precio y la disponibilidad que se muestran
    siguen las reglas de `crear_pedido`, que los vuelve a calcular. **El catálogo queda en
    memoria durante la sesión**: solo se vuelve a leer al deslizar hacia abajo, al tocar
    "Reintentar" o al cambiar de distribuidor, de bodega o de cuenta (mientras llega el nuevo
    no se muestra el anterior: el catálogo lleva el distribuidor y la bodega para los que se
    cargó). Entretanto, la BD puede cambiar precios, listas y stock, así que lo
    que se ve puede estar desactualizado. **Al confirmar, el carrito vuelve a leer el catálogo**
    y valida disponibilidad y precios (ver "Carrito y envío del pedido" abajo); la que decide es
    la BD (`crear_pedido`, con bloqueo de fila), nunca el catálogo en memoria.
  - **Inicio:** `pedidos` con `select('*, items:pedido_items(*)')`, filtrando por
    `distribuidor_id`, `cliente_id` (el `cliente_negocio_id` de la membresía activa; la RLS ya
    limita a los de su bodega) y `creado_en >=` 90 días atrás o el inicio del mes anterior, lo
    que sea más antiguo; del más reciente al más antiguo. **El último pedido se lee aparte y sin
    límite de fecha** (`select()` con los mismos filtros de distribuidor y bodega,
    `order('creado_en', desc)`, `limit(1)`, sin líneas): una bodega cuyo último pedido tiene más
    de 90 días lo sigue viendo, y "Aún no tienes pedidos" solo aparece si nunca hizo uno. Con
    las dos lecturas calcula en la app: el último pedido (de cualquier estado), lo comprado en
    el mes en curso (suma de `total_centimos` sin cancelados) y su variación contra el mes
    anterior (redondeada; "igual" solo con totales idénticos), y "Lo que más pides" (suma de
    `cantidad × factor` por `producto_id` en pedidos no cancelados de los últimos 90 días,
    máximo 6). Los meses se cuentan en la zona del distribuidor; la app solo conoce
    `America/Lima` (UTC−5) y usa ese desfase para cualquier otra `zona_horaria`. No muestra
    pedido mínimo, hora de corte ni promociones: la BD no tiene esos datos.
  - **Carrito: solo en memoria.** "+" y "Agregar" llenan un carrito local, con el tope del stock
    disponible del producto (compartido entre sus presentaciones). No se guarda en la BD; se
    vacía al cerrar la app, al cambiar de distribuidor o de sesión. El pedido se crea con
    `crear_pedido` (siguiente punto).
- **`app_movil`: carrito, envío y pedidos de la bodega (rol cliente).** La app **nunca escribe
  las tablas de pedidos**: crea con `crear_pedido` y cancela con `cambiar_estado_pedido`; lo
  demás son lecturas filtradas por `distribuidor_id` y `cliente_id` (el `cliente_negocio_id` de
  la membresía activa).
  - **Cómo arma el carrito.** Cada línea es una presentación con su cantidad, acotada por el stock
    disponible del producto (compartido entre sus presentaciones). Además elige entrega
    (`recojo` o `reparto`), condición de pago (`contado` o `credito`), método de pago y una nota
    (hasta 300 caracteres). `reparto` exige que la bodega tenga `direccion`. `credito` solo se
    ofrece si la bodega tiene `credito_habilitado`, y queda deshabilitado (la app dice por qué
    producto) mientras el carrito tenga alguno con `acepta_credito = false`; el crédito disponible es
    `limite_credito_centimos` menos la deuda, que la app calcula sumando
    `saldo_pendiente_centimos` de los pedidos a crédito no cancelados con saldo (leídos de a 1000
    filas, el máximo de PostgREST). La base repite todas estas reglas (`crear_pedido`); las de la
    app solo evitan mandar un pedido que se sabe rechazado. El carrito, las opciones y el estado
    del envío se reinician cuando cambia el **`id` de la membresía activa**; releer las
    membresías (ver "Datos del negocio") no lo cambia y por eso no los vacía.
  - **Cómo envía.** Al confirmar, la app vuelve a leer el catálogo, revisa las líneas y el total
    mostrado (si los precios cambiaron avisa el total nuevo y pide confirmar otra vez) y llama
    `crear_pedido` con `p_items` y **sin `p_cliente_id`** (para una bodega la base usa la de su
    membresía). **Idempotencia:** la app genera un UUID v4 (`p_clave_idempotencia`) por intento de
    compra y lo reutiliza mientras no cambien las líneas ni las opciones; una confirmación
    mientras hay otra en curso se ignora. Respuestas de la base que dejan claro que no se creó
    nada (`P0001` stock, `P0002` producto no disponible, `P0003` distribuidor sin recibir pedidos,
    `P0004` crédito, `42501` sin acceso, `22023`) se muestran con su aviso y el carrito se
    conserva. **Fallo ambiguo** (sin respuesta, tiempo agotado de 20 s, error desconocido): el
    pedido pudo crearse, así que antes de dejar editar el carrito la app busca en `pedidos` por
    `clave_idempotencia` (con `distribuidor_id` y `cliente_id`); si aparece, es un éxito con ese
    id. Si no se puede buscar, el carrito queda bloqueado con "Comprobar de nuevo". Si no aparece, el
    intento anterior queda como pendiente: antes de usar una clave nueva se vuelve a buscar la
    pendiente. Un éxito vacía el carrito y lleva a "Pedido enviado", que lee el pedido por id.
    **Límite aceptado:** `.timeout` no cancela la petición, así que una petición de `crear_pedido`
    que aterriza en la base **después** de la última búsqueda por clave no se detecta desde la
    app (y un reintento con otra clave crearía un segundo pedido). Cerrarlo exige un cambio en la
    base de datos (ver sección 9).
  - **Cómo lista y lee.** "Mis pedidos": `pedidos` con `select('*, items:pedido_items(*)')`,
    del más reciente al más antiguo, de a 30 con `range`, con filtro opcional por `estado`
    (Pendientes: `recibido` y `confirmado`; En camino: `en_camino` y `listo_recojo`; Entregados;
    Cancelados). El detalle lee el pedido con `items:pedido_items(*)` y
    `eventos:pedido_eventos(*)` y arma la línea de tiempo según `despacho` y `estado`. Se
    actualizan al entrar a la pantalla y al deslizar hacia abajo; no hay Realtime.
  - **Cómo cancela.** Solo desde `recibido`: `cambiar_estado_pedido(p_pedido_id, 'cancelado',
    p_nota)` con el motivo (obligatorio, hasta 200 caracteres, sin espacios sobrantes) como nota.
    `P0006` (transición no válida), `42501` (el distribuidor ya lo confirmó: un cliente solo
    cancela desde `recibido`) y `P0002` (el pedido ya no es visible) se avisan como "ya no se puede
    cancelar" y se vuelve a leer el detalle y la lista; cualquier otro error pide reintentar. Al cancelar se vuelven a leer el detalle, la lista, el
    catálogo (el stock se liberó), el resumen del inicio, la deuda a crédito y las cifras del
    perfil.
  - **Cómo repite.** "Repetir" no llama a la base: suma al carrito, desde el catálogo vigente,
    cada línea del pedido que siga disponible, acotada por el stock (descontando lo que el carrito
    ya reserva del mismo producto) y a los precios actuales. Las líneas que ya no existen o no
    tienen stock no entran, y la app dice cuántas se ajustaron y cuántas no están.
- **`app_movil`: aviso de pago con comprobante ("Ya pagué", migración 11).**
  - **Dónde.** En el detalle del pedido, la tarjeta **"Pagos"** (`SeccionPagosPedido`, en
    `features/comprobantes`). Es una sola tarjeta para todo lo que tiene que ver con pagar el
    pedido, en este orden: el botón "Ya pagué", "Pagos registrados" (los pagos que el
    distribuidor ya anotó, ver la sección de pagos y deuda) y "Comprobantes enviados" (solo los
    `pendiente` y `rechazado`: uno `aprobado` ya es un pago registrado y no se repite). Cada
    parte sale solo si tiene algo; sin ninguna, la tarjeta no aparece.
    Ofrece "Ya pagué" mientras el pedido tenga saldo, no esté `cancelado` y no tenga un
    comprobante `pendiente`; debajo lista los enviados (`comprobantes_pago` filtrando por
    `pedido_id`, del más reciente al más antiguo) con su estado: "En revisión" o "Rechazado" con el
    `motivo_rechazo` (los confirmados salen de esta lista). Un pedido pagado o cancelado y sin avisos no muestra la
    tarjeta. Se vuelve a leer con el pedido (al entrar y al deslizar hacia abajo); no hay
    Realtime. El comprobante adjunto al pedir (carrito, migración 10) aparece aquí como un
    aviso "En revisión" por el total: mientras no lo respondan no se ofrece "Ya pagué".
  - **Cómo envía.** La bodega elige la foto con la misma hoja y el mismo selector del carrito
    (`shared/elegir_imagen.dart`: cámara o galería, achicada a 1600 px; la app no acepta una de
    más de 5 MB), el monto (propone el saldo; mayor a 0 y hasta el saldo), el método
    (`billetera_digital` o `transferencia`; propone el del pedido, nunca `efectivo`) y, si
    quiere, el número de operación (hasta 60). Primero sube la foto con el `ComprobantesRepositorio`
    del carrito (bucket `comprobantes`, `<distribuidor_id>/<cliente_id>/<uuid v4>.<ext>`, **sin
    `upsert`**) y después llama `enviar_comprobante_pago` con esa ruta. Si el aviso falla, al
    reintentar reutiliza la foto ya subida; si lo que falló fue la subida, sube de nuevo con otro
    nombre (una foto subida no se reemplaza ni se borra, así que puede quedar alguna sin
    comprobante).
  - **Fallos.** `P0006` (pedido cancelado, ya pagado o con un comprobante en revisión): lo dice y
    vuelve a leer el pedido; `22023`: pide revisar el monto; `42501` y `P0002`: la cuenta no puede
    avisar pagos de ese pedido; cualquier otro (o la subida): pide revisar la conexión. El pago
    no se registra hasta que el distribuidor lo confirma.
- **`app_movil`: perfil y datos del negocio.**
  - **Cifras del perfil:** `pedidos` con `select('total_centimos')`, filtrando por
    `distribuidor_id`, `cliente_id`, `estado <> 'cancelado'` y `creado_en >=` el 1 de enero
    00:00 del año en curso **en la zona del distribuidor** (la app solo conoce `America/Lima`,
    UTC−5, como en el inicio), de a 1000 filas con `order('creado_en')` y `order('id')`. Muestra
    cuántos son y la suma de `total_centimos`. Mientras cargan o si fallan se muestra "—".
  - **Perfil de la persona:** `perfiles` filtrando por su `id` (`auth.uid()`); de ahí el nombre
    del encabezado. El teléfono del encabezado es `clientes_negocio.telefono`
    (`perfiles.telefono` queda nulo con el ingreso por correo). "Contactar a mi distribuidor"
    usa `distribuidores.telefono`.
  - **Datos del negocio (`/perfil/datos`):** la bodega edita **RUC o DNI** (solo si está vacío),
    **dirección** (hasta 200), **referencia** (hasta 200) y **teléfono** (hasta 20) con
    **`completar_datos_negocio(p_distribuidor_id, ...)`**, enviando **solo los campos que
    cambiaron** (uno nulo o vacío no cambia su columna y un campo con valor no se puede dejar
    vacío: la app lo avisa antes de llamar). El nombre de la persona se cambia con un `update` de
    **`perfiles.nombre`** filtrado por su `id` (la RLS solo permite esa columna; como un `update`
    no permitido no da error, la app comprueba que se haya cambiado una fila). El nombre del
    negocio (`nombre_negocio`) lo cambia el distribuidor, nunca la app. Si falla cualquiera de las
    dos escrituras la pantalla se queda abierta con el aviso; si ambas funcionan se relee el
    acceso y se vuelve al perfil (o al carrito, si se llegó con `?volver=carrito` desde
    "Cambiar"; cualquier otro valor se ignora). Las dos escrituras no son atómicas: si los datos
    ya se guardaron y falla el nombre, igual se relee el acceso antes de avisar el error, y un
    refresco fallido tras guardar igual muestra "Datos guardados". El teléfono nuevo se valida
    como en el registro (celular de 9 dígitos); uno que no cambió no se valida.
  - **Releer las membresías sin vaciar el carrito.** Tras guardar, `ControlAcceso.
    refrescarMembresias()` vuelve a leer `membresias` (misma consulta que al entrar) y reemplaza
    en su sitio la lista y la activa **sin pasar por `Cargando`**, para que el carrito vea la
    dirección nueva. La activa sigue siendo la del mismo `distribuidor_id` (si ya no existe, se
    elige con las reglas de siempre). `recargar()` no sirve para esto: pasa por `Cargando` y
    reinicia todo. Si la lectura falla se conserva el estado.
  - **Repartidor:** el perfil es reducido (su nombre, "Repartidor de {distribuidor}", cambiar de
    distribuidor si tiene varios y cerrar sesión); `/perfil/datos` lo redirige a su zona.
  - **Foto de perfil:** tocar la foto abre "Tomar foto", "Elegir de la galería" y, si ya hay
    una, "Quitar foto". La app sube la imagen (reducida a 1600 px) a
    `avatares/<perfil_id>/foto-<marca>.<ext>`, guarda la ruta en `perfiles.avatar_ruta` y borra la
    anterior (si no puede borrarla, queda sin uso). Sin foto se ven las iniciales.
  - **"Direcciones de entrega"** (`/perfil/direcciones`): muestra la del negocio (se edita en
    "Datos del negocio") y las adicionales de `direcciones_entrega`, que la bodega agrega, edita
    y borra (máximo 10). Editar o borrar la que el pedido en curso tenía elegida la actualiza o
    la quita de ese pedido.
  - **"Usuarios del negocio"** (`/perfil/usuarios`): solo lectura, con `usuarios_de_mi_negocio`.
    Explica que a una persona nueva la invita el distribuidor.
  - **Quién hizo cada pedido.** Con `pedidos.creado_por` y esa misma lista de personas, el
    detalle del pedido dice "Pedido por ti", "Pedido por {nombre}" o "Pedido por tu
    distribuidor" (quien no es de la bodega: admin o vendedor que lo registró a su nombre). En
    "Mis pedidos" solo se avisa lo que hizo otro ("· Por {nombre}"). Si el pedido no guarda
    autor o la lista no se pudo leer, no se muestra nada. Límite conocido: una persona que el
    distribuidor movió a otra bodega ya no está en la lista, y sus pedidos anteriores se ven
    como "del distribuidor".
  - **"Notificaciones"** (`/notificaciones`, por encima de la barra): los 50 avisos más
    recientes de `notificaciones`. Tocar uno lo marca como leído y abre su pedido; "Marcar
    leídas" las marca todas. La campana del inicio muestra cuántas hay sin leer y se actualiza
    sola con Realtime (`insert` en `notificaciones` con `perfil_id` = la persona). No hay push.
- **Notificaciones push (migración 12).**
  - **Camino completo:** cambia un pedido → trigger de la migración 10 inserta en
    `notificaciones` → trigger `notificaciones_pedir_push` hace
    `net.http_post(<push_funcion_url>, {"notificacion_id": "<uuid>"})` con la cabecera
    `x-push-secreto` → la Edge Function `enviar-push` (`supabase/functions/enviar-push`) lee la
    notificación y los `dispositivos_push` de esa persona con la clave de servicio y manda un
    mensaje por FCM (HTTP v1) a cada token.
  - **El trigger no hace nada** si la persona no tiene dispositivos, si la base no tiene
    `pg_net` o Vault (Postgres local, CI) o si en Vault no están `push_funcion_url` y
    `push_secreto`. Nunca hace fallar la inserción: un error queda como `warning` en el log.
    El envío es asíncrono (`pg_net`): no retrasa el cambio de estado del pedido y no se
    reintenta.
  - **La función** solo acepta `POST` con el secreto correcto (`401` si no) y un
    `notificacion_id` con forma de uuid (`400`). No recibe el texto desde fuera: lo lee de la
    tabla. Responde `{"enviados", "fallos", "borrados"}`. Un token que Firebase ya no reconoce
    (`UNREGISTERED`, `404`) se borra de `dispositivos_push`. Secretos: `PUSH_SECRETO` y
    `FIREBASE_SERVICE_ACCOUNT`. `verify_jwt = false` (`supabase/config.toml`): la llama la base,
    no una persona.
  - **El mensaje** lleva `notification` (`title` = `titulo`, `body` = `cuerpo`) y `data` con
    `notificacion_id`, `distribuidor_id` y, si hay, `pedido_id`.
  - **La app** (`features/notificaciones`, `ControlPush`): con una membresía activa inicia
    Firebase desde Dart con los valores `FIREBASE_*` del entorno, pide permiso, obtiene el token
    y llama a `registrar_dispositivo` (de nuevo si Firebase lo cambia o si entra otra persona).
    Al cerrar sesión llama a `quitar_dispositivo` y pide a Firebase olvidar el token. Tocar un
    aviso abre el detalle del pedido si es del distribuidor activo; si es de otro, o no trae
    pedido, abre "Notificaciones". Con la app abierta el sistema no muestra el aviso: se vuelve
    a leer la campana. Sin los valores `FIREBASE_*`, o sin permiso, no hay push y todo lo demás
    funciona.
  - Se usa el **token de registro** de FCM (`getToken`), que es el destino `message.token` de la
    función. `firebase_messaging` 17 lo marca obsoleto a favor de `register()` (Installation
    ID): migrar exige cambiar la app y la función a la vez.
- **Carrito: dirección y comprobante.**
  - "Cambiar" (junto a la dirección) abre una hoja para elegir entre la dirección del negocio y
    las adicionales; lo elegido viaja como `p_direccion_entrega_id` (nada si es la del negocio).
    Con una dirección elegida se puede pedir con reparto aunque el negocio no tenga la suya.
  - Al contado con Yape/Plin o transferencia (y total mayor a 0) aparece "Comprobante de pago":
    sin adjuntarlo, "Confirmar pedido" está deshabilitado. La imagen se sube **antes** de
    confirmar a `comprobantes/<distribuidor_id>/<bodega>/<uuid>.<ext>` y su ruta viaja como
    `p_comprobante_ruta`. En efectivo y a crédito no se pide ni se envía (a crédito el pedido se
    manda directo). Es la misma regla de `crear_pedido`: la app solo la adelanta.
  - `P0007` quita el comprobante adjunto y `P0008` la dirección elegida, para que la persona los
    vuelva a poner. Los dos forman parte de la huella del intento (cambian la clave de
    idempotencia).
  - El detalle del pedido muestra "Comprobante de pago: Enviado" si lo tiene.
- **`user_metadata.distribuidor_activo` es la preferencia de la app móvil.** El panel debe usar
  su propia clave (por ejemplo `distribuidor_activo_panel`): una persona puede ser `admin` en un
  distribuidor y `cliente` en otro, y cada app elige entre membresías distintas.
- **`panel_web`: ya lo implementa** (`features/sesion`, mismo diseño que la app móvil). Entra con
  correo y contraseña. Lee las membresías de la persona con
  `select('*, distribuidor:distribuidores(*)')` filtrando por `perfil_id`, y se queda con las
  **útiles para el panel**: `estado = 'activa'`, rol `admin` o `vendedor` y distribuidor visible.
  Ninguna → pantalla "Sin acceso al panel"; una → entra directo; varias → elige en
  `seleccion-distribuidor`. La preferencia se guarda en
  **`user_metadata.distribuidor_activo_panel`**. La sección Configuración es solo del `admin`.
  Si el distribuidor está `suspendido` o `cancelado`, el panel sigue abierto y muestra un aviso
  fijo (la BD ya rechaza los pedidos nuevos con `P0003`).
- **`panel_web`: revisión de comprobantes de pago (migración 11), en la sección Pedidos.**
  Admin y vendedor. Incluye el comprobante adjunto al pedir (`pedidos.comprobante_ruta`,
  migración 10), que llega como un comprobante más.
  - **Qué lee.** Los que esperan revisión: `comprobantes_pago` con
    `select('*, pedido:pedidos!inner(numero, estado, saldo_pendiente_centimos)')` filtrando por
    `distribuidor_id` y `estado = 'pendiente'`, del más antiguo al más nuevo (tope 200). Con eso
    muestra el aviso "N comprobantes de pago por revisar", la lista para elegir uno (abre su
    pedido en la etapa que le toca) y la etiqueta "Por revisar" en la fila del pedido, en lugar
    de su estado de pago. En el detalle del pedido, dentro de Cobro, lista todos los comprobantes
    de ese pedido (`pedido_id`), el pendiente primero.
  - **La foto.** El bucket es privado: se muestra con `createSignedUrl(imagen_ruta, 3600)`.
  - **Qué escribe.** "Confirmar pago" → `aprobar_comprobante_pago(p_comprobante_id,
    p_monto_centimos)`; el monto solo se manda si el distribuidor lo corrigió (propone el del
    comprobante, sin pasar del saldo). "Rechazar comprobante" → `rechazar_comprobante_pago` con
    el motivo (obligatorio). De un pedido cancelado o ya pagado solo se ofrece rechazar. `P0006`
    se avisa como "ya fue revisado" y `22023` como monto mayor al saldo; en los dos casos se
    vuelve a leer.
  - **En vivo.** Un canal de Realtime aparte del de los pedidos escucha `insert` y `update` de
    `comprobantes_pago` filtrando por `distribuidor_id`: un comprobante que llega o que revisa
    otra persona aparece sin actualizar. Va aparte para que un fallo ahí no corte los pedidos en
    vivo.
- **`panel_web`: direcciones de entrega de una bodega (migración 10).** Admin y vendedor, solo
  lectura: las crea, edita y borra la bodega desde la app.
  - **Qué lee.** `direcciones_entrega` con `select()` filtrando por `cliente_negocio_id`, de la
    más antigua a la más nueva (`creado_en`, `id`).
  - **Ficha del cliente.** La tarjeta "Entrega" muestra la dirección del negocio y, debajo,
    "Otras direcciones (N)" con la etiqueta, la dirección y la referencia de cada una. Sin
    adicionales se ve como antes.
  - **"Nuevo pedido".** Con reparto y un cliente que tiene adicionales aparece "Dirección de
    entrega": "Dirección del negocio" (por defecto) o una de las otras. La elegida viaja como
    `p_direccion_entrega_id`; con la del negocio, con recojo o sin adicionales el parámetro no se
    manda. Cambiar de cliente olvida la elegida. `P0008` (el cliente la borró mientras tanto) se
    avisa como dato no válido y la lista se vuelve a leer.

### Pagos y deuda (`app_movil`, rol cliente, solo lectura)

La bodega ve lo que debe y los pagos que le registró el distribuidor (panel) o el repartidor;
la app no registra ni avisa pagos y no cambia la base. Pantalla `/perfil/pagos` (fila "Pagos y
deuda" en Perfil), tarjeta "Debes S/ X" en Inicio y sección "Pagos" en el detalle del pedido.
El repartidor no ve nada de esto.

**Definiciones** (céntimos enteros). Sobre los pedidos de la bodega con
`estado <> 'cancelado'` y `saldo_pendiente_centimos > 0`:

- **Deuda** = suma del saldo de los pedidos `entregado` (contado o crédito).
- **Vencido** = suma del saldo de los pedidos `entregado`, a crédito, con `vence_en` anterior a
  hoy. "Hoy" es la fecha en la zona del distribuidor (`desfaseZonaDistribuidor`, UTC-5).
- **Por pagar al recibir** = suma del saldo de los pedidos no entregados a **contado**.
- **Crédito usado** = suma del saldo de los pedidos a **crédito**, entregados o no. Es la misma
  regla de `crear_pedido` y de `CreditoRepositorio.deuda`.
- **Crédito disponible** = `creditoDisponible(bodega, usado)`
  (`features/carrito/domain/opciones_pedido.dart`). Solo con crédito habilitado; sin límite no
  hay disponible. **Excepción: crédito bloqueado.** `crear_pedido` rechaza todo pedido a crédito
  (`P0004`, "La bodega tiene deuda vencida") mientras la bodega tenga un pedido a crédito con
  saldo y `vence_en` anterior a hoy, aunque el límite alcance. Con crédito habilitado y **vencido
  > 0** la app trata el crédito como bloqueado y el disponible es `0`: Pagos y deuda muestra
  "Disponible S/ 0.00" y, en rojo, "Crédito bloqueado por deuda vencida"; el carrito muestra
  "Bloqueado por deuda vencida" en la opción "Crédito" y no deja confirmar a crédito ("Tienes
  deuda vencida. Paga para volver a comprar a crédito."), y el envío revalida igual.

Los totales salen de los saldos de `pedidos`, nunca de sumar `pagos`: un pago anulado
(`anulado_en` no nulo) se muestra tachado con la etiqueta "Anulado" y no cuenta en ningún total.

**Lecturas** (todas con `distribuidor_id` y la bodega activa; la pantalla descarta datos de otra
identidad; la RLS ya deja al cliente leer los pedidos y pagos de su bodega):

1. **Pedidos con saldo:** `pedidos` con `distribuidor_id`, `cliente_id`,
   `estado <> 'cancelado'` y `saldo_pendiente_centimos > 0`, paginado de 1000 en 1000 con orden
   estable. De ahí salen la deuda, lo vencido, lo que se paga al recibir, el crédito usado y la
   lista "Pedidos por pagar" (vencidos primero, luego por `vence_en` y por fecha de creación).
2. **Pagos recibidos:** `pagos` con `distribuidor_id` y `cliente_id`, orden `creado_en desc,
   id desc`, de 30 en 30, con el número de pedido embebido (`pedido:pedidos(numero)`).
3. **Pagos de un pedido:** `pagos` con `pedido_id` y `distribuidor_id`, orden `creado_en asc, id asc`
   (los anulados incluidos). Alimenta "Pagos registrados", dentro de la tarjeta "Pagos" del
   detalle (la misma del botón "Ya pagué" y los comprobantes enviados); esa parte no se muestra
   si no hay pagos o si la lectura falla.

Qué invalida qué (`invalidarCuenta`: estado de cuenta, lista de pagos y la deuda a crédito del
carrito). Se invalida al: entrar a Pagos y deuda, deslizar para refrescar Pagos, Inicio o el
detalle de un pedido, crear o cancelar un pedido (`invalidarTrasPedido`) y cuando la base rechaza
una cancelación (`P0006`, `42501` o `P0002`: el pedido cambió por otro lado). Los pagos de un
pedido (`pagosDePedido`) se vuelven a leer solo al refrescar el detalle. El vencido y el orden se
calculan al mostrar, con la hora de ese momento, sobre los pedidos tal como se leyeron.

---

## 8. Seed de desarrollo

`supabase/seed.sql` (solo local y DEV). Se carga como rol de servicio con `supabase db reset` y al
final de `bash supabase/tests/run.sh`. Ids fijos con prefijo `5eed0000-0000-0000-`. Las cuentas se
insertan en `auth.users` **sin contraseña**: sirven para RLS y permisos, no para iniciar sesión.

- Planes `basico` (9900) y `pro` (19900), con valores de ejemplo.
- **Licores del Norte (demo)**, `activo`, suscripción `activa` (plan `pro`), con el tema de la
  sección 6:
  - 5 categorías (ron, pisco, whisky, cerveza, vino), 30 productos con `unidad_base` `botella` y
    stock entre 60 y 600 (registrado también como movimiento `ingreso`).
  - Presentaciones "Botella" (factor 1), "Caja x12" (factor 12) y "Six pack" (factor 6, solo
    cervezas): 66 en total. Precio por volumen en cada botella desde 12 unidades.
  - Lista "Mayorista" con 10 presentaciones (botella y caja del primer producto de cada categoría).
  - Personal: `admin.licores@`, `vendedor.licores@`, `repartidor.licores@` (`example.com`).
  - Bodegas: El Roble (crédito, límite 500000, plazo 15 días; Rosa Quispe), San Martín (lista
    Mayorista; Martín Salas), La Esquina (contado; Lucía Paredes).
- **ElectroMayor (demo)**, `activo`, suscripción `activa` (plan `basico`):
  - 2 categorías, 8 productos con `unidad_base` `unidad`, presentaciones "Unidad" (factor 1) y
    "Pack x10" (factor 10).
  - `admin.electro@`; tiendas Tienda Centro (Rosa Quispe) y Tienda Norte (Jorge Huamán).
- **Rosa Quispe** (`bodega.roble@example.com`) es cliente en los dos distribuidores.
- Super Admin: `superadmin@example.com`.
- Invitaciones vigentes 30 días, rol `cliente`: `DEMA2345` (Licores, La Esquina) y `DEMA6789`
  (ElectroMayor, Tienda Norte).
- Sin pedidos: se crean desde la app.

### Cómo correr las pruebas

Solo requiere PostgreSQL (16 o 17) y `psql`; no hace falta Docker ni Supabase CLI. Un shim simula
lo mínimo de Supabase (`auth.users`, `auth.uid()`, `storage`, roles y la publicación de Realtime).

```bash
bash supabase/tests/run.sh       # todas las migraciones, todas las pruebas y el seed
bash supabase/tests/run.sh 3     # solo las primeras 3 migraciones y sus pruebas
dart run melos run db:test       # lo mismo que la primera línea
```

Usa `PGHOST`, `PGPORT`, `PGUSER` (def. `postgres`) y `PGPASSWORD` del entorno. Crea y borra la
base `distribuidores_test` (y `distribuidores_test_concurrencia` y
`distribuidores_test_concurrencia_pagos` para las pruebas de concurrencia).
Termina con `TODO OK`. En CI corre en el job `sql` de `.github/workflows/ci.yml`.

| Archivo | Cubre |
|---|---|
| `00_infra_test.sql` | El shim y las ayudas de prueba |
| `01_identidad_test.sql` | Aislamiento, invitaciones, canje y freno, membresías |
| `02_catalogo_test.sql` | Catálogo, stock, listas, Storage, protección de bodegas |
| `03_pedidos_test.sql` | `crear_pedido`, precio, crédito, idempotencia, estados, repartidor |
| `03_concurrencia_test.sh` | Dos pedidos simultáneos por el mismo stock; reintento simultáneo; permiso perdido mientras se espera el bloqueo de la bodega |
| `04_cobros_test.sql` | Pagos, anulación, cancelación con pagos |
| `04_concurrencia_pagos_test.sh` | Dos pagos simultáneos por el saldo completo; pago y cancelación simultáneos, en los dos órdenes |
| `05_plataforma_test.sql` | Planes, suscripciones, alta y estado de distribuidores |
| `06_ajustes_test.sql` | Catálogo visible para cliente y repartidor; `crear_pedido` con la categoría inactiva; `execute` de `public.rls_auto_enable()` si existe |
| `06_seguridad_test.sql` | Barrido: RLS, grants, `search_path`, políticas, montos `bigint`; `anon` ejecuta solo `consultar_invitacion` |
| `07_registro_test.sql` | `consultar_invitacion` (datos, casos nulos, freno por dirección, orden de cabeceras y `x-forwarded-for` falsificado, cabecera ausente, limpieza de intentos viejos), `completar_datos_negocio` |
| `08_categorias_test.sql` | `categorias.imagen_url`: el admin la pone, la cambia y la quita; la bodega la lee; vendedor, cliente y admin de otro distribuidor no la escriben |
| `09_solo_contado_test.sql` | `productos.acepta_credito`: por defecto `true`, solo el admin lo cambia, la bodega lo lee; `crear_pedido` rechaza a crédito (`P0004`, nombrando el producto) sin dejar pedido ni reserva, y al contado pide normal |
| `10_app_cliente_test.sql` | Foto de perfil (ruta propia, Storage `avatares`), `direcciones_entrega` (aislamiento, columnas, tope), Storage `comprobantes`, `crear_pedido` con comprobante (`P0007`) y dirección (`P0008`), notificaciones (quién las recibe, lectura, marcado) y `usuarios_de_mi_negocio` |
| `11_comprobantes_test.sql` | Bucket `comprobantes` (privado; quién sube y quién lee; nadie reemplaza ni borra); `enviar_comprobante_pago` (solo la bodega del pedido, validaciones, uno en revisión por pedido, foto propia y sin reusar); lectura por rol; `aprobar_comprobante_pago` (registra el pago, monto corregido, pedido cancelado o saldo insuficiente) y `rechazar_comprobante_pago` (motivo); pago anulado; crédito en partes; bodega inactiva; Realtime y permisos; comprobante adjunto al pedir (nace pendiente por el total, no se duplica al repetir la clave, se aprueba como los demás, en efectivo no entra y su foto no sirve para otro aviso) |
| `12_push_test.sql` | El trigger del push con `pg_net` y Vault simulados: no hace nada sin ellos, sin los secretos o sin dispositivos; pide el push con el id y el secreto; un fallo no impide crear la notificación. `quitar_dispositivo` |

---

## 9. Pendientes

- [x] Validación en el navegador, con la marca real de DEV, de los colores de la marca en el
      panel: hecha el 2026-12-04 con Licores del Norte (naranja con morado y luego verde con
      dorado) en Dashboard, Pedidos y Configuración.
- [ ] Validación sobre Supabase real de las direcciones de entrega en el panel: en DEV todavía
      no hay ninguna `direcciones_entrega`; falta ver la ficha y "Nuevo pedido" con una dirección
      creada desde la app.
- [x] Validación sobre Supabase real de la migración 11, hecha en DEV el 2026-12-02 con la app
      del cliente y el panel: un pedido con comprobante adjunto entró solo a la revisión (trigger
      `pedidos_comprobante_al_pedir`) y se aprobó (pago registrado, pedido pagado); un "Ya pagué"
      parcial (`enviar_comprobante_pago`) se rechazó con motivo y la bodega lo vio. El panel recibió
      ambos por Realtime y mostró las fotos del bucket `comprobantes`.
- [ ] Notificaciones push: el código está (migración 12, Edge Function `enviar-push`, app
      móvil). Falta la configuración que no va al repo (proyecto de Firebase, valores en
      `env/*.json`, secretos de la función y de Vault; ver el README) y probarlo en un teléfono
      real. Nunca se envió un push de verdad.
- [ ] Validación sobre Supabase real de la migración 10: falta el bucket `avatares` (foto de
      perfil) y Realtime sobre `notificaciones`. Ya comprobado en DEV el 2026-12-02: la bodega sube
      al bucket `comprobantes`, el admin lee la foto y `crear_pedido` acepta el comprobante leyendo
      el `storage.objects` real.

- [ ] Proveedor de SMS para el login por celular (decisión de Hz3r y Jair103; tiene costo por
      mensaje). No cambia el esquema.
- [ ] Valores reales de los planes (nombres, precios, topes).
- [x] Validación sobre Supabase real: el trigger sobre `auth.users`, las políticas de
      `storage.objects`, el bucket `catalogo` y la publicación de Realtime, verificados en DEV el
      2026-11-22.
- [ ] Validación sobre Supabase real (rama de Supabase o `supabase start`): la carga del seed con
      `supabase db reset` y los asesores de seguridad y rendimiento.
- [ ] `crear_pedido` desde la app móvil: una petición que aterriza después de la última búsqueda
      por `clave_idempotencia` no se detecta (el tiempo de espera de la app no cancela la
      petición) y un reintento con otra clave crearía un segundo pedido. Cerrarlo exige un cambio
      de base de datos (por ejemplo, que el servidor rechace una clave nueva mientras haya una
      petición anterior de la misma bodega en curso, o una función que consulte por clave con el
      mismo bloqueo de la bodega). Decisión de Hz3r; el panel no se ve afectado.
