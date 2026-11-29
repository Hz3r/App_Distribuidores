# Carrito, pedidos y perfil — Plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Que una bodega pueda revisar su carrito, enviar el pedido con `crear_pedido`, ver y cancelar sus pedidos, repetirlos y administrar su perfil.

**Architecture:** Cuatro cortes verticales dentro de `apps/app_movil/lib/src/features/{carrito,pedidos,perfil}`, cada uno con `domain` puro (probado sin Flutter), `data` (Supabase detrás de una interfaz) y `presentation` (Riverpod generado + pantallas). Toda lectura lleva la identidad distribuidor + bodega y la pantalla descarta datos de una identidad anterior.

**Tech Stack:** Flutter, Riverpod 3 con `riverpod_generator`, go_router, supabase_flutter, modelos de `packages/core` (`Pedido`, `PedidoItem`, `PedidoEvento`, `ClienteNegocio`, `Membresia`).

**Spec:** `docs/superpowers/specs/2026-11-29-carrito-pedidos-perfil-design.md` (léelo completo antes de tu tarea; los textos en español de la interfaz salen de ahí).

## Global Constraints

- Solo se toca `apps/app_movil/` y `docs/`. **Nunca** `apps/panel_web/`, `supabase/` ni `packages/core/`.
- Sin dependencias nuevas en `pubspec.yaml` (`url_launcher` ya está; no hay `intl` ni `uuid`).
- Dinero en céntimos enteros; para mostrar, `int.formatoSoles` de `core`.
- Providers con `@riverpod` (generados). Tras cambiarlos: `dart run melos run gen` desde la raíz.
- Lecturas de red: `retry: sinReintentos` (`lib/src/shared/lectura_vigente.dart`).
- La bodega y su dirección/crédito salen de `membresiaActivaProvider` → `Membresia.clienteNegocio`.
- Zona horaria: `desfaseZonaDistribuidor` (`features/inicio/domain/resumen_compras.dart`), UTC−5.
- Pruebas: reutiliza `test/soporte/dobles_cliente.dart`, `test/catalogo/montar_cliente.dart`, `test/catalogo/fabricas.dart`, `test/inicio/fabricas_pedidos.dart`, `test/sesion/acceso_fijo.dart`. Los dobles nuevos de repositorio van en `test/soporte/dobles_cliente.dart`.
- Antes de cada commit, desde la raíz: `dart format apps packages`, `dart run melos run analyze` (0 avisos), `dart run melos run test` (verde). Flutter está en `/opt/flutter/bin`.
- Commits con Conventional Commits y scope `app_movil`. No hagas `git push`.

## Review Focus

1. **Doble toque o red lenta al confirmar:** dos toques seguidos producen una sola llamada a `crear` (Tarea 2).
2. **Cambio de distribuidor mientras se envía:** la respuesta de la identidad anterior no vacía el carrito nuevo ni navega (Tarea 2).
3. **"Cargar más" después de que entró un pedido nuevo:** las páginas se desplazan; la lista no muestra un pedido dos veces (Tarea 3).
4. **Eventos incompletos o desordenados:** un pedido cancelado desde `recibido`, o con eventos que llegan sin orden, arma una línea de tiempo coherente (Tarea 2).
5. **Teléfonos con formato libre:** `+51 987 654 321`, `987654321`, `(01) 555-1234` y un texto sin dígitos producen un enlace válido o ninguno, nunca una excepción (Tarea 4).

---

### Task 1: Pantalla del carrito (sin envío)

**Files:**
- Create: `lib/src/features/carrito/domain/lineas_carrito.dart`, `lib/src/features/carrito/domain/opciones_pedido.dart`, `lib/src/features/carrito/domain/credito_repositorio.dart`, `lib/src/features/carrito/data/credito_repositorio_supabase.dart`, `lib/src/features/carrito/presentation/widgets/linea_carrito_tile.dart`, `lib/src/features/carrito/presentation/widgets/tarjeta_entrega_pago.dart`
- Modify: `lib/src/features/carrito/presentation/carrito_providers.dart`, `lib/src/features/carrito/presentation/carrito_screen.dart` (hoy es un marcador)
- Test: `test/carrito/lineas_carrito_test.dart`, `test/carrito/opciones_pedido_test.dart`, `test/carrito/carrito_screen_test.dart`

**Interfaces:**
- Consumes: `Catalogo`, `observarCatalogo(ref)`, `precioUnitario`, `disponibleEnCarrito`, `compararTexto`, `Carrito`, `carritoActualProvider`, `membresiaActivaProvider`.
- Produces:

```dart
// lineas_carrito.dart
enum ProblemaLinea { noDisponible, excedeStock }
class LineaCarrito {
  final String presentacionId;
  final Producto? producto;          // null si noDisponible
  final Presentacion? presentacion;  // null si noDisponible
  final int cantidad;
  final int disponible;              // disponibleEnCarrito; 0 si noDisponible
  final int precioUnitarioCentimos;  // 0 si noDisponible
  final int subtotalCentimos;        // precio × cantidad; 0 si noDisponible
  final ProblemaLinea? problema;
}
class ResumenCarrito {
  final List<LineaCarrito> lineas;   // por nombre de producto, luego de presentación
  final int unidades;                // suma de cantidades de líneas sin noDisponible
  final int totalCentimos;           // suma de subtotales
  bool get tieneProblemas;
  bool get vacio;
}
ResumenCarrito resumirCarrito(Catalogo catalogo, Carrito carrito);

// opciones_pedido.dart
class OpcionesPedido { // inmutable, ==/hashCode, copyWith
  const OpcionesPedido({this.despacho = DespachoPedido.reparto,
    this.condicion = CondicionPago.contado, this.metodo = MetodoPago.efectivo, this.nota = ''});
}
const largoMaximoNota = 300;
int? creditoDisponible({required ClienteNegocio? bodega, required int deudaCentimos});
String? motivoBloqueo({required ResumenCarrito resumen, required OpcionesPedido opciones,
  required ClienteNegocio? bodega, required int? creditoDisponible});

// credito_repositorio.dart
abstract interface class CreditoRepositorio {
  Future<int> deuda({required String distribuidorId, required String clienteId});
}

// carrito_providers.dart (se agregan)
opcionesPedidoActualesProvider  // Notifier<OpcionesPedido>, keepAlive, se reinicia como CarritoActual; método fijar(OpcionesPedido)
carritoBloqueadoProvider        // Notifier<bool>, keepAlive, false al cambiar de membresía; método fijar(bool)
creditoRepositorioProvider
deudaCreditoProvider(distribuidorId, clienteId) // FutureProvider.family<int>, autoDispose, sinReintentos
```

Reglas que el código debe cumplir (los tests las fijan):
- Una presentación está "en el catálogo" si aparece en un producto activo, de categoría activa (o sin categoría), y ella misma está activa — igual que `productosDelCatalogo`.
- `excedeStock` cuando `cantidad > disponible` (también `disponible == 0`). El subtotal se calcula con la cantidad actual.
- `creditoDisponible`: `null` si la bodega es nula, no tiene `creditoHabilitado` o no tiene límite; si no, `max(0, limite − deuda)`.
- `motivoBloqueo`, en este orden, devuelve: `'Tu carrito está vacío.'`; `'Corrige los productos marcados para continuar.'`; reparto con dirección nula o en blanco → `'Agrega la dirección de tu negocio para pedir con reparto.'`; crédito con `creditoDisponible == null` → `'No pudimos consultar tu crédito. Inténtalo de nuevo.'`; crédito con total mayor al disponible → `'El total supera tu crédito disponible.'`; si no, `null`.
- `CarritoActual.agregar/fijar/quitar/vaciar` no hacen nada mientras `carritoBloqueadoProvider` sea `true`; `OpcionesPedidoActuales.fijar` tampoco.
- `deuda`: suma de `saldo_pendiente_centimos` en `pedidos` con `distribuidor_id`, `cliente_id`, `condicion_pago = 'credito'` y `estado != 'cancelado'`.

- [ ] **Step 1: Tests de dominio que fallan.** En `lineas_carrito_test.dart`: línea normal (precio por volumen aplicado a la cantidad), presentación ausente → `noDisponible` con subtotal 0 y fuera de `unidades`, producto inactivo → `noDisponible`, cantidad 8 con disponible 5 → `excedeStock`, dos presentaciones del mismo producto que juntas exceden el stock → la que excede queda marcada, orden por nombre. En `opciones_pedido_test.dart`: un caso por cada rama de `creditoDisponible` y de `motivoBloqueo` con los textos exactos de arriba, y el orden de prioridad (vacío gana a problemas).
- [ ] **Step 2:** `cd apps/app_movil && flutter test test/carrito` → fallan por símbolos inexistentes.
- [ ] **Step 3:** Implementa `lineas_carrito.dart` y `opciones_pedido.dart`.
- [ ] **Step 4:** `flutter test test/carrito` → verde.
- [ ] **Step 5: Tests de pantalla que fallan** (`carrito_screen_test.dart`, con `montarCliente`): carrito vacío muestra "Tu carrito está vacío" y el botón "Ir al catálogo"; con dos líneas muestra nombres, "Subtotal (3 productos)" y el total; tocar (+) sube la cantidad y el total; (+) deshabilitado al llegar al disponible; (−) en 1 quita la línea; "Vaciar" pide confirmación y vacía solo al aceptar; línea `excedeStock` muestra "Solo quedan N" y "Ajustar a N", y "Confirmar pedido" está deshabilitado con el motivo visible; línea `noDisponible` muestra "Ya no está disponible" y "Quitar"; sin `creditoHabilitado` no existe la opción "Crédito"; con crédito habilitado muestra "Disponible S/ …" usando un `CreditoRepositorio` doble; reparto sin dirección muestra el motivo y deshabilita; elegir "Recojo" oculta la dirección y habilita; con `carritoBloqueadoProvider` en `true` los controles de línea están deshabilitados.
- [ ] **Step 6:** Implementa repositorio, providers (`dart run melos run gen`), widgets y `CarritoScreen` según el boceto 5.1 del spec. "Confirmar pedido" se habilita con `motivoBloqueo == null` y **en esta tarea su `onPressed` no hace nada** (la Tarea 2 lo conecta); deja el botón en un widget propio `BotonConfirmarPedido` dentro de `carrito_screen.dart`. "Cambiar" navega a `AppRutas.perfil`. El campo de nota limita a `largoMaximoNota`. La pantalla se usa en `/carrito` y en `/catalogo/producto/:id/carrito`; conserva el comportamiento de "atrás" que ya prueba `test/router/atras_test.dart`.
- [ ] **Step 7:** Verificación global (ver Global Constraints) y commit `feat(app_movil): pantalla del carrito con entrega y pago`.

---

### Task 2: Enviar el pedido y pantalla "Pedido enviado"

**Files:**
- Create: `lib/src/features/pedidos/domain/pedidos_repositorio.dart`, `lib/src/features/pedidos/data/pedidos_repositorio_supabase.dart`, `lib/src/features/pedidos/domain/fallo_envio.dart`, `lib/src/features/pedidos/domain/clave_idempotencia.dart`, `lib/src/features/pedidos/domain/linea_tiempo.dart`, `lib/src/features/pedidos/domain/textos_pedido.dart`, `lib/src/shared/fechas.dart`, `lib/src/features/pedidos/presentation/pedidos_providers.dart`, `lib/src/features/pedidos/presentation/envio_pedido.dart`, `lib/src/features/pedidos/presentation/pedido_enviado_screen.dart`, `lib/src/features/pedidos/presentation/widgets/linea_tiempo_pedido.dart`
- Modify: `lib/src/features/carrito/presentation/carrito_screen.dart`, `lib/src/config/rutas.dart`, `lib/src/router/app_router.dart`, `lib/src/router/destino.dart` (solo si hace falta para la ruta nueva)
- Delete: `lib/src/features/checkout/` y la ruta `AppRutas.checkout`
- Test: `test/pedidos/fallo_envio_test.dart`, `test/pedidos/clave_idempotencia_test.dart`, `test/pedidos/linea_tiempo_test.dart`, `test/shared/fechas_test.dart`, `test/pedidos/envio_pedido_test.dart`, `test/pedidos/pedido_enviado_screen_test.dart`

**Interfaces:**
- Consumes (Tarea 1): `resumirCarrito`, `OpcionesPedido`, `motivoBloqueo`, `creditoDisponible`, `opcionesPedidoActualesProvider`, `carritoBloqueadoProvider`, `deudaCreditoProvider`, `BotonConfirmarPedido`.
- Produces:

```dart
// pedidos_repositorio.dart
typedef ItemPedido = ({String presentacionId, int cantidad});
abstract interface class PedidosRepositorio {
  Future<String> crear({required String distribuidorId, required List<ItemPedido> items,
    required String claveIdempotencia, required DespachoPedido despacho,
    required CondicionPago condicion, required MetodoPago metodo, String? nota});
  Future<String?> idPorClave({required String distribuidorId, required String clienteId,
    required String claveIdempotencia});
  Future<Pedido?> porId({required String distribuidorId, required String clienteId,
    required String id}); // con items y eventos embebidos
}
// fallo_envio.dart
enum TipoFallo { stock, noDisponible, distribuidorCerrado, credito, sinAcceso, rechazado, ambiguo }
({TipoFallo tipo, String mensaje}) clasificarFallo(Object error);
// clave_idempotencia.dart
String nuevaClaveIdempotencia([Random? azar]); // UUID v4 en minúsculas
String huellaIntento(Carrito carrito, OpcionesPedido opciones); // igual ⇔ mismo contenido y mismas opciones
// linea_tiempo.dart
enum EstadoPaso { cumplido, siguiente, pendiente, cancelado }
class PasoPedido { final String titulo; final DateTime? fecha; final EstadoPaso estado; final String? detalle; }
List<PasoPedido> lineaDeTiempo(Pedido pedido);
// textos_pedido.dart
String etiquetaEstadoPedido(EstadoPedido e); // recibido→'Pendiente', confirmado→'Confirmado', enCamino→'En camino', listoRecojo→'Listo para recoger', entregado→'Entregado', cancelado→'Cancelado'
String textoEntrega(Pedido p);  // 'Reparto a {dirección}' | 'Reparto' (sin dirección) | 'Recojo en tienda'
String textoPago(Pedido p);     // 'Contado · Efectivo' | 'Contado · Yape / Plin' | 'Contado · Transferencia' | 'Crédito · …' | sin método: solo la condición
int unidadesDe(Pedido p);       // suma de cantidades de items
// fechas.dart
String fechaCorta(DateTime instante, {required DateTime ahora, Duration desfaseZona = desfaseZonaDistribuidor});
// 'Hoy, 10:24 a.m.' | '18 nov · 9:10 a.m.' | '18 nov 2025 · 9:10 a.m.' (otro año)
// pedidos_providers.dart
pedidosRepositorioProvider
pedidoPorIdProvider(id)          // FutureProvider.family<Pedido?>, autoDispose, sinReintentos; lee identidad de membresiaActiva
void invalidarTrasPedido(Ref ref); // hoy: catalogoProvider y resumenComprasProvider. Tareas 3 y 4 agregan los suyos.
// envio_pedido.dart
class EstadoEnvio { final bool enviando; final bool porComprobar; final String? aviso; }
envioPedidoProvider // Notifier<EstadoEnvio>, keepAlive, se reinicia al cambiar el id de la membresía activa
//   Future<String?> confirmar({required int totalMostrado}); // id del pedido si se creó
//   Future<String?> comprobar();                             // id si el pedido existía
//   void descartarAviso();
// rutas.dart
static String pedidoEnviado(String id) => '$pedidos/enviado/$id';
```

Reglas:
- `crear` llama al RPC `crear_pedido` con `p_distribuidor_id`, `p_items` (`[{presentacion_id, cantidad}]`), `p_clave_idempotencia`, `p_despacho`, `p_condicion_pago`, `p_metodo_pago`, `p_nota` (nota en blanco → `null`); no envía `p_cliente_id`. Los valores de enum van en snake_case como en `docs/contrato.md` §2.
- `clasificarFallo`: `PostgrestException` con código `P0001` → `stock` (mensaje de la base + `' Ajusta la cantidad.'`), `P0002` → `noDisponible`, `P0003` → `distribuidorCerrado`, `P0004` → `credito`, `42501` → `sinAcceso` (textos del spec §5.2); cualquier otro código SQLSTATE de 5 caracteres → `rechazado`, `'No se pudo enviar el pedido.'`; todo lo demás (sin código, otra excepción, tiempo agotado) → `ambiguo`.
- `confirmar`, en orden: si ya está `enviando` o `porComprobar` devuelve `null` sin hacer nada; pone `enviando` y `carritoBloqueadoProvider` en `true`; relee el catálogo (`ref.refresh(catalogoProvider.future)`; si falla → aviso `'No se pudo enviar el pedido. Revisa tu conexión e inténtalo de nuevo.'`, nada se envió); recalcula `resumirCarrito` y `motivoBloqueo`: con problemas → aviso `'Algunos productos cambiaron. Revisa tu carrito.'`; con otro motivo → ese motivo; si el total difiere de `totalMostrado` → aviso `'Los precios cambiaron. El total ahora es {S/ x}. Confirma de nuevo.'`; si no, usa la clave vigente (nueva si `huellaIntento` cambió desde la última) y llama a `crear`.
- Éxito: renueva la clave, desbloquea, vacía carrito y reinicia opciones, llama `invalidarTrasPedido` y devuelve el id.
- Fallo definitivo: aviso con el mensaje; desbloquea; con `stock` o `noDisponible` invalida `catalogoProvider`; la clave se conserva.
- Fallo `ambiguo`: llama `idPorClave`. Con id → éxito. Con `null` → aviso de conexión, desbloquea, misma clave. Si `idPorClave` lanza → `porComprobar = true`, carrito sigue bloqueado, aviso `'No pudimos comprobar si tu pedido se envió.'`. `comprobar()` repite solo la búsqueda con las mismas tres salidas.
- Toda continuación tras un `await` verifica que el id de la membresía activa sea el mismo que al empezar; si cambió, no toca estado ni carrito y devuelve `null`.
- `lineaDeTiempo`: pasos "Enviado", "Confirmado por el distribuidor", "En camino" (reparto) o "Listo para recoger" (recojo), "Entregado". La fecha de un paso es la del **primer** evento (por `creadoEn`, sin asumir orden de llegada) cuyo `estadoNuevo` es el de ese paso; "Enviado" usa el evento de creación o `pedido.creadoEn`. Un paso anterior al estado actual sin evento propio cuenta como `cumplido` sin fecha. El primero no cumplido es `siguiente`, el resto `pendiente`. Si el pedido está `cancelado`: solo los pasos cumplidos y un paso final `'Cancelado'` con estado `cancelado`, la fecha del evento de cancelación y `detalle = motivoCancelacion`.
- `fechaCorta` convierte a la zona con `desfaseZona`; "Hoy" compara fechas en esa zona; meses `ene feb mar abr may jun jul ago set oct nov dic`; hora de 12 h con `a.m.`/`p.m.`.
- `/pedidos/enviado/:id` es una ruta de primer nivel (sin barra inferior), declarada de modo que no la capture `/pedidos/:id` de la Tarea 3. Un repartidor que la abre va a `/repartidor` (regla existente de `destino.dart`).

- [ ] **Step 1: Tests de dominio que fallan.** `fallo_envio_test.dart`: un caso por código y `Exception('socket')` → `ambiguo`. `clave_idempotencia_test.dart`: formato `^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$`, dos llamadas difieren, `huellaIntento` igual para carritos con el mismo contenido armados en distinto orden y distinta al cambiar cantidad, despacho, condición, método o nota. `linea_tiempo_test.dart`: recién creado (Enviado cumplido, Confirmado `siguiente`, resto `pendiente`); recojo usa "Listo para recoger"; entregado completo; **cancelado desde `recibido`** (pasos: Enviado, Cancelado con motivo); **eventos en orden inverso** dan las mismas fechas; estado `enCamino` sin evento `confirmado` → Confirmado `cumplido` sin fecha. `fechas_test.dart`: los tres formatos, `12:05 p.m.`, `12:30 a.m.`, y un instante `03:30Z` que en Lima es el día anterior a `ahora` (no dice "Hoy").
- [ ] **Step 2:** `flutter test test/pedidos test/shared` → fallan.
- [ ] **Step 3:** Implementa dominio, `fechas.dart` y el repositorio Supabase (`porId` con `select('*, items:pedido_items(*), eventos:pedido_eventos(*)')` filtrando por distribuidor y bodega).
- [ ] **Step 4:** `flutter test test/pedidos test/shared` → verde.
- [ ] **Step 5: Tests de `EnvioPedido` que fallan** (`envio_pedido_test.dart`, `ProviderContainer` con dobles de `PedidosRepositorio` y `CatalogoRepositorio`): éxito devuelve id, vacía carrito, reinicia opciones y llama `crear` con items, despacho, condición, método y nota (en blanco → `null`); **dos `confirmar` sin esperar = una llamada a `crear`**; reintento tras `rechazado` usa la misma clave; cambiar una cantidad entre intentos cambia la clave; catálogo recargado con menos stock → no llama `crear` y deja el aviso de productos; precio distinto → no llama `crear`, aviso con el total nuevo, y un segundo `confirmar` con ese total sí llama; `P0001` conserva el carrito e invalida el catálogo; ambiguo + `idPorClave` devuelve id → éxito; ambiguo + `null` → aviso y carrito editable; ambiguo + `idPorClave` lanza → `porComprobar` y `carritoBloqueadoProvider == true`, luego `comprobar()` con id → éxito y desbloqueo; **cambiar la membresía activa mientras `crear` está pendiente → al resolverse no vacía el carrito nuevo y devuelve `null`**.
- [ ] **Step 6:** Implementa `envio_pedido.dart` y providers; `dart run melos run gen`; tests en verde.
- [ ] **Step 7: Tests de pantalla que fallan.** En `carrito_screen_test.dart` (agregar): tocar "Confirmar pedido" muestra "Enviando…" y, al crear, navega a `/pedidos/enviado/<id>` con el carrito vacío; un aviso se muestra en la pantalla; en `porComprobar` aparece "Comprobar de nuevo". `pedido_enviado_screen_test.dart`: muestra "¡Pedido enviado!", "{Distribuidor} revisará y confirmará tu pedido #1043.", N.º, productos, entrega, pago, total y la línea de tiempo; "Ver mis pedidos" va a `/pedidos`; "Seguir comprando" va a `/catalogo`; si `porId` lanza o devuelve `null` siguen "¡Pedido enviado!" y los dos botones; "atrás" no vuelve a `/carrito`.
- [ ] **Step 8:** Conecta `BotonConfirmarPedido`, crea la pantalla y el widget de línea de tiempo, agrega la ruta (navegar con `go`, no `push`), elimina `features/checkout` y `AppRutas.checkout` y ajusta los tests de router que lo mencionen.
- [ ] **Step 9:** Verificación global y commit `feat(app_movil): enviar pedido y pantalla de pedido enviado`.

---

### Task 3: Mis pedidos, detalle, cancelar y repetir

**Files:**
- Create: `lib/src/features/pedidos/domain/filtro_pedidos.dart`, `lib/src/features/pedidos/domain/repetir.dart`, `lib/src/features/pedidos/presentation/lista_pedidos.dart`, `lib/src/features/pedidos/presentation/detalle_pedido_screen.dart`, `lib/src/features/pedidos/presentation/widgets/tarjeta_pedido.dart`, `lib/src/features/pedidos/presentation/widgets/etiqueta_estado.dart`
- Modify: `lib/src/features/pedidos/domain/pedidos_repositorio.dart` (+ implementación y doble), `lib/src/features/pedidos/presentation/pedidos_providers.dart`, `lib/src/features/pedidos/presentation/pedidos_screen.dart` (marcador), `lib/src/config/rutas.dart`, `lib/src/router/app_router.dart`, `lib/src/router/estructura_cliente.dart`, `lib/src/features/inicio/domain/resumen_compras.dart` + `inicio_screen.dart` (reemplazar `etiquetaEstado` por `etiquetaEstadoPedido` y borrar la vieja)
- Test: `test/pedidos/filtro_pedidos_test.dart`, `test/pedidos/repetir_test.dart`, `test/pedidos/lista_pedidos_test.dart`, `test/pedidos/pedidos_screen_test.dart`, `test/pedidos/detalle_pedido_screen_test.dart`

**Interfaces:**
- Consumes (Tarea 2): `PedidosRepositorio`, `pedidoPorIdProvider`, `invalidarTrasPedido`, `lineaDeTiempo` + `LineaTiempoPedido` (widget), `etiquetaEstadoPedido`, `textoEntrega`, `textoPago`, `unidadesDe`, `fechaCorta`. (Tarea 1): `Carrito`, `disponibleEnCarrito`, `carritoActualProvider`.
- Produces:

```dart
// pedidos_repositorio.dart (se agregan)
Future<List<Pedido>> listar({required String distribuidorId, required String clienteId,
  Set<EstadoPedido>? estados, required int desde, int cantidad = tamanoPaginaPedidos}); // con items
Future<void> cancelar({required String pedidoId, required String motivo});
const tamanoPaginaPedidos = 30;
// filtro_pedidos.dart
enum FiltroPedidos { todos, pendientes, enCamino, entregados, cancelados }
extension on FiltroPedidos { String get etiqueta; Set<EstadoPedido>? get estados; } // todos → null
// repetir.dart
typedef ResultadoRepetir = ({Carrito carrito, int agregados, int ajustados, int noDisponibles});
ResultadoRepetir repetirPedido({required Pedido pedido, required Catalogo catalogo, required Carrito carrito});
String mensajeRepetir(ResultadoRepetir r);
// lista_pedidos.dart
class PaginaPedidos { final String distribuidorId; final String clienteId; final FiltroPedidos filtro;
  final List<Pedido> pedidos; final bool hayMas; final bool cargandoMas; }
filtroPedidosActualProvider // Notifier<FiltroPedidos>, reinicia a todos al cambiar de distribuidor
listaPedidosProvider        // AsyncNotifier<PaginaPedidos>, sinReintentos; método cargarMas()
// rutas.dart
static String detallePedido(String id) => '$pedidos/$id';
```

Reglas:
- Etiquetas de filtro: `Todos`, `Pendientes`, `En camino`, `Entregados`, `Cancelados`; estados según spec §5.4.
- `listar`: orden `creado_en` descendente, `range(desde, desde + cantidad - 1)`, filtro de estados en la consulta. `hayMas` = la página llegó completa.
- `cargarMas` pide desde `pedidos.length` y **descarta ids ya presentes**; no hace nada si ya está cargando o no hay más; si falla, conserva la lista y deja de cargar.
- `repetirPedido`: recorre los items en orden; presentación fuera del catálogo → `noDisponibles++`; si no, intenta sumar `item.cantidad` con `Carrito.agregar(..., disponible: disponibleEnCarrito(...))` usando el carrito ya acumulado; si entró completa → `agregados++`; si entró menos (pero más que 0) → `ajustados++`; si no entró nada → `noDisponibles++`.
- `mensajeRepetir`: `'Se agregaron N productos.'` (singular `'Se agregó 1 producto.'`) + `' M se ajustaron por stock.'` + `' K ya no están disponibles.'`, omitiendo las partes en cero; si `agregados + ajustados == 0` → `'Ningún producto de este pedido está disponible ahora.'`.
- Repetir en la interfaz: si no entró nada, muestra el mensaje y no navega; si entró algo, fija el carrito, va a `/carrito` y muestra el mensaje. No actúa si `carritoBloqueadoProvider` es `true`.
- Cancelar: solo visible con estado `recibido`; diálogo con motivo obligatorio (máx. 200); llama `cancelar` → RPC `cambiar_estado_pedido(p_pedido_id, p_estado: 'cancelado', p_nota)`. Éxito: invalida el detalle, la lista y `invalidarTrasPedido`. `PostgrestException` `P0006` → `'El pedido ya no se puede cancelar.'` y recarga el detalle; otro error → `'No se pudo cancelar. Inténtalo de nuevo.'`.
- `invalidarTrasPedido` ahora también invalida `listaPedidosProvider`.
- La lista se refresca al tocar la pestaña Pedidos (en `estructura_cliente.dart`) y con deslizar hacia abajo. `/pedidos/:id` es subruta de la pestaña (con barra inferior).
- Detalle según spec §5.5; pedido inexistente → "No encontramos este pedido" con botón a la lista.

- [ ] **Step 1: Tests de dominio que fallan.** `filtro_pedidos_test.dart`: estados y etiquetas de cada filtro. `repetir_test.dart`: todo entra; presentación ausente; pedido de 10 con disponible 4 → entra 4 y cuenta `ajustados`; carrito previo conserva sus líneas y limita lo que entra; dos items del mismo producto comparten stock; nada disponible → mensaje "Ningún producto…"; singular y plural del mensaje.
- [ ] **Step 2:** `flutter test test/pedidos` → fallan. Implementa. Verde.
- [ ] **Step 3: Tests de `listaPedidosProvider` que fallan** (`lista_pedidos_test.dart`): primera página con `hayMas` según tamaño; cambiar filtro vuelve a consultar con sus estados; `cargarMas` agrega; **`cargarMas` cuyo resultado repite un id ya cargado no lo duplica**; `cargarMas` que falla conserva la lista; al cambiar de distribuidor la página anterior no se expone (identidad distinta → cargando).
- [ ] **Step 4:** Implementa repositorio y providers; `dart run melos run gen`; verde.
- [ ] **Step 5: Tests de pantalla que fallan.** `pedidos_screen_test.dart`: tarjetas con "Pedido #1043", fecha, "4 productos · S/ 162.30" y etiqueta "Pendiente"; chip "Entregados" filtra; vacío sin filtro "Aún no tienes pedidos" + botón al catálogo; vacío con filtro "No hay pedidos en este estado"; "Cargar más" visible solo con `hayMas`; "Ver detalle" navega; "Repetir" llena el carrito y va a `/carrito`. `detalle_pedido_screen_test.dart`: muestra items, totales, entrega, pago y línea de tiempo; "Cancelar pedido" solo en `recibido`; no deja confirmar sin motivo; al cancelar llama `cancelar` con el motivo; `P0006` muestra su mensaje; un pedido a crédito muestra saldo pendiente.
- [ ] **Step 6:** Implementa pantallas, widgets y rutas.
- [ ] **Step 7:** Verificación global y commit `feat(app_movil): mis pedidos, detalle, cancelar y repetir`.

---

### Task 4: Perfil, datos del negocio y documentación

**Files:**
- Create: `lib/src/features/perfil/domain/cifras_anio.dart`, `lib/src/features/perfil/domain/contacto.dart`, `lib/src/features/perfil/domain/perfil_repositorio.dart`, `lib/src/features/perfil/data/perfil_repositorio_supabase.dart`, `lib/src/features/perfil/presentation/perfil_providers.dart`, `lib/src/features/perfil/presentation/datos_negocio_screen.dart`
- Modify: `lib/src/features/perfil/presentation/perfil_screen.dart` (marcador), `lib/src/features/sesion/presentation/control_acceso.dart`, `lib/src/features/pedidos/presentation/pedidos_providers.dart`, `lib/src/features/carrito/presentation/carrito_screen.dart` ("Cambiar" → `AppRutas.datosNegocio`), `lib/src/config/rutas.dart`, `lib/src/router/app_router.dart`, `test/sesion/acceso_fijo.dart`, `docs/contrato.md`
- Test: `test/perfil/cifras_anio_test.dart`, `test/perfil/contacto_test.dart`, `test/perfil/perfil_screen_test.dart`, `test/perfil/datos_negocio_screen_test.dart`, `test/sesion/control_acceso_test.dart` (agregar)

**Interfaces:**
- Consumes: `membresiaActivaProvider`, `controlAccesoProvider` (`cerrarSesion`, `ConAcceso.membresias`), `invalidarTrasPedido`, `desfaseZonaDistribuidor`.
- Produces:

```dart
// control_acceso.dart
Future<void> refrescarMembresias(); // silencioso
// cifras_anio.dart
DateTime inicioDeAnio(DateTime ahora, {Duration desfaseZona = desfaseZonaDistribuidor}); // instante UTC del 1 de enero 00:00 en esa zona
// contacto.dart
String iniciales(String nombre);          // 'Bodega Don Pepe' → 'BD'; una palabra → sus 2 primeras letras; vacío → '?'
Uri? enlaceLlamada(String? telefono);     // tel:+51987654321
Uri? enlaceWhatsapp(String? telefono);    // https://wa.me/51987654321
// perfil_repositorio.dart
abstract interface class PerfilRepositorio {
  Future<({int pedidos, int compradoCentimos})> cifrasDesde({required String distribuidorId,
    required String clienteId, required DateTime desde});
  Future<Perfil?> miPerfil();
  Future<void> guardarNombre(String nombre);
  Future<void> completarDatos({required String distribuidorId, String? documento,
    String? direccion, String? referencia, String? telefono});
}
// perfil_providers.dart
perfilRepositorioProvider; cifrasAnioProvider (lleva identidad, sinReintentos); miPerfilProvider
// rutas.dart
static const String datosNegocio = '$perfil/datos';
```

Reglas:
- `refrescarMembresias`: sin sesión o si el estado no es `ConAcceso`, no hace nada. Relee las membresías y reemplaza `membresias` y `activa` **sin pasar por `Cargando`**; `activa` es la membresía del mismo `distribuidorId` que la actual (si ya no existe, aplica `elegirActiva`). Si la lectura falla conserva el estado y relanza. El carrito no se vacía porque el `id` de la membresía no cambia.
- `cifrasDesde`: pedidos con `estado != 'cancelado'` y `creado_en >= desde`; cuenta y suma de `total_centimos`.
- Teléfonos: se quedan solo los dígitos. 9 dígitos que empiezan en `9` → se antepone `51`. 11 dígitos que empiezan en `51` → tal cual. Para WhatsApp cualquier otro caso → `null`. Para llamada, 6 o más dígitos → `tel:` con los dígitos (con `+` si lleva código de país); menos → `null`.
- Perfil de cliente según boceto 5.7. Teléfono del encabezado: `clienteNegocio.telefono`. "Cliente de {distribuidor.nombreVisible}". Cifras con el año en curso en la zona del distribuidor; mientras cargan o si fallan, muestran "—".
- Filas "Direcciones de entrega", "Usuarios del negocio", "Notificaciones": deshabilitadas, con "Próximamente".
- "Contactar a mi distribuidor": hoja inferior con "Llamar" y "WhatsApp" (`launchUrl`; cada opción solo si su enlace no es `null`). Sin teléfono utilizable: "Tu distribuidor aún no registró un teléfono".
- "Cambiar de distribuidor" solo con más de una membresía; va a `AppRutas.seleccionDistribuidor`.
- "Cerrar sesión" pide confirmación y usa el flujo existente (`features/sesion/presentation/cerrar_sesion.dart`).
- **Repartidor:** nombre de la persona, "Repartidor de {distribuidor}", "Cambiar de distribuidor" (si aplica) y "Cerrar sesión". Nada más. `/perfil/datos` no es accesible para él (ya lo redirige `destino.dart`; agrega el caso a `test/router/destino_test.dart`).
- Datos del negocio (`/perfil/datos`, con barra inferior): nombre del negocio de solo lectura con "Lo cambia tu distribuidor"; RUC/DNI editable solo si está vacío; dirección (máx. 200), referencia (máx. 200), teléfono (máx. 20); "Tu nombre" (obligatorio, máx. 80). Un campo que tenía valor no se puede guardar vacío: `'Este dato no se puede dejar vacío.'`. Guardar: `completarDatos` solo con los campos que cambiaron, `guardarNombre` si cambió, luego `refrescarMembresias()` e invalidar `miPerfilProvider`; éxito → aviso "Datos guardados" y vuelve; error → `'No se pudieron guardar los datos. Inténtalo de nuevo.'` sin salir.
- `invalidarTrasPedido` ahora también invalida `cifrasAnioProvider`.
- `docs/contrato.md` §7: agrega cómo la app arma el carrito, envía (`crear_pedido`, idempotencia, fallo ambiguo con búsqueda por `clave_idempotencia`), lista, cancela y repite pedidos, y cómo edita datos (`completar_datos_negocio` + `perfiles.nombre`). Corrige la fila de la migración 7 ("Aún no aplicada en DEV" → aplicada el 2026-11-25). El spec no se edita.

- [ ] **Step 1: Tests de dominio que fallan.** `cifras_anio_test.dart`: `inicioDeAnio` para `2026-11-29T15:00Z` → `2026-01-01T05:00Z`; para `2027-01-01T03:00Z` (aún 31 dic en Lima) → `2026-01-01T05:00Z`. `contacto_test.dart`: iniciales (dos palabras, una, vacío, espacios extra, minúsculas → mayúsculas); **teléfonos `+51 987 654 321`, `987654321`, `51987654321` → `https://wa.me/51987654321` y `tel:+51987654321`; `(01) 555-1234` → WhatsApp `null`, llamada `tel:015551234`; `abc`, `''` y `null` → ambos `null`**.
- [ ] **Step 2:** Rojo → implementa → verde.
- [ ] **Step 3: Test de `refrescarMembresias` que falla** (en `control_acceso_test.dart`): tras refrescar, `activa.clienteNegocio.direccion` es la nueva, el estado nunca fue `Cargando` (registra los estados con `container.listen`), y un carrito con líneas sigue igual; si la lectura falla el estado no cambia. Implementa (y su equivalente en `ControlAccesoFijo`).
- [ ] **Step 4: Tests de pantalla que fallan.** `perfil_screen_test.dart`: cliente ve nombre del negocio, persona y teléfono, "Cliente de …", cifras "26" y "S/ 18,400.00" (el formato que dé `formatoSoles`), las tres filas con "Próximamente" que no navegan, "Cambiar de distribuidor" ausente con una sola membresía y presente con dos, "Cerrar sesión" pide confirmación y solo cierra al aceptar; contactar sin teléfono muestra su mensaje; repartidor no ve cifras, "Datos del negocio" ni "Contactar"; al cambiar de distribuidor no se muestran las cifras del anterior. `datos_negocio_screen_test.dart`: RUC con valor está deshabilitado; vaciar la dirección existente muestra el error y no guarda; guardar llama `completarDatos` solo con lo cambiado y `guardarNombre` solo si cambió, luego `refrescarMembresias`; error del repositorio deja la pantalla abierta con su mensaje.
- [ ] **Step 5:** Implementa repositorio, providers (`dart run melos run gen`), pantallas, ruta y el cambio de "Cambiar" en el carrito.
- [ ] **Step 6:** Actualiza `docs/contrato.md`.
- [ ] **Step 7:** Verificación global y commit `feat(app_movil): perfil y datos del negocio`.
