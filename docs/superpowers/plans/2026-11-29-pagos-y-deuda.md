# Pagos y deuda — Plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Que la bodega vea en la app cuánto debe, qué está vencido, su crédito, los pedidos por pagar y los pagos que le registraron.

**Architecture:** Feature nueva `apps/app_movil/lib/src/features/pagos/` con `domain` puro (cálculo del estado de cuenta y textos), `data` (lecturas de `pedidos` y `pagos` en Supabase detrás de una interfaz) y `presentation` (Riverpod generado + pantalla). Accesos desde Perfil, Inicio y el detalle del pedido. Solo lectura.

**Tech Stack:** Flutter, Riverpod 3 (`riverpod_generator`), go_router, supabase_flutter, modelos `Pedido` y `Pago` de `packages/core`.

**Spec:** `docs/superpowers/specs/2026-11-29-pagos-y-deuda-design.md` (léelo completo; los textos de la interfaz salen de ahí).

## Global Constraints

- Solo se toca `apps/app_movil/` y `docs/contrato.md`. **Nunca** `apps/panel_web/`, `supabase/` ni `packages/core/`.
- Sin dependencias nuevas.
- Dinero en céntimos enteros; para mostrar, `int.formatoSoles`.
- Providers con `@riverpod`; tras cambiarlos, `dart run melos run gen` desde la raíz (revierte lo que regenere en `apps/panel_web`).
- Lecturas de red con `retry: sinReintentos`, `autoDispose` (se releen al entrar).
- Toda lectura lleva distribuidor + bodega desde `membresiaActivaProvider`; la pantalla descarta valores de otra identidad (patrón `valorVigente`, como `observarPedidos` / `observarCifras`).
- Fechas: `fechaCorta` / `fechaDia` de `lib/src/shared/fechas.dart`; zona `desfaseZonaDistribuidor`.
- Crédito disponible con la función existente `creditoDisponible` de `features/carrito/domain/opciones_pedido.dart` (no la dupliques).
- Pruebas: dobles en `test/soporte/dobles_cliente.dart`; montaje con `test/catalogo/montar_cliente.dart`; fábricas en `test/inicio/fabricas_pedidos.dart` y `test/catalogo/fabricas.dart`.
- Antes de cada commit, desde la raíz: `dart format apps packages`, `dart run melos run analyze` (0 avisos), `dart run melos run test` (verde). Flutter en `/opt/flutter/bin`.
- Commits con Conventional Commits y scope `app_movil`. No hagas `git push`.

## Review Focus

1. **`vence_en` es una fecha sin hora:** "Vence hoy" / "Vencido hace 1 día" se comparan contra la fecha de hoy en Lima, no contra UTC; a las 21:00 de Lima (02:00 UTC del día siguiente) un pedido que vence hoy sigue diciendo "Vence hoy" (Tarea 1).
2. **Pagos anulados:** se muestran tachados y no cambian ningún total (los totales salen de los saldos) (Tarea 1).
3. **Cambio de distribuidor con la pantalla abierta:** no se muestran ni un instante la deuda o los pagos del anterior (Tarea 1).
4. **"Cargar más" de pagos tras un pago nuevo:** las páginas se desplazan; no se repite un pago (Tarea 1).
5. **Bodega sin crédito o sin límite:** la fila de crédito no aparece y nada lanza excepción (Tarea 1).

---

### Task 1: Estado de cuenta y pantalla "Pagos y deuda"

**Files:**
- Create: `lib/src/features/pagos/domain/estado_cuenta.dart`, `lib/src/features/pagos/domain/cuenta_repositorio.dart`, `lib/src/features/pagos/data/cuenta_repositorio_supabase.dart`, `lib/src/features/pagos/presentation/cuenta_providers.dart`, `lib/src/features/pagos/presentation/pagos_screen.dart`, widgets que necesites en `lib/src/features/pagos/presentation/widgets/`
- Modify: `lib/src/config/rutas.dart`, `lib/src/router/app_router.dart`, `lib/src/features/perfil/presentation/perfil_screen.dart`
- Test: `test/pagos/estado_cuenta_test.dart`, `test/pagos/cuenta_providers_test.dart`, `test/pagos/pagos_screen_test.dart`, `test/pagos/parametros_cuenta_test.dart` (o el nombre que uses para fijar columnas/filtros de la capa de datos), `test/router/destino_test.dart` (agregar)

**Interfaces:**
- Consumes: `Pedido`, `Pago`, `ClienteNegocio`, `creditoDisponible`, `fechaCorta`, `fechaDia`, `desfaseZonaDistribuidor`, `membresiaActivaProvider`, `relojProvider` (inicio), `sinReintentos`, `valorVigente`, `textoPago`/`etiquetaEstadoPedido` si sirven.
- Produces:

```dart
// estado_cuenta.dart
class EstadoCuenta {
  final int deudaCentimos;
  final int vencidoCentimos;
  final int porPagarAlRecibirCentimos;
  final int creditoUsadoCentimos;
  final int? limiteCreditoCentimos;     // null sin crédito habilitado
  final int? creditoDisponibleCentimos; // creditoDisponible(...)
  final List<Pedido> porPagar;          // ordenados según spec 5.1
  bool get alDia;                       // deuda == 0 && porPagar.isEmpty
}
EstadoCuenta calcularEstadoCuenta({required List<Pedido> pedidosConSaldo,
  required ClienteNegocio? bodega, required DateTime ahora,
  Duration desfaseZona = desfaseZonaDistribuidor});
bool estaVencido(Pedido p, {required DateTime ahora, Duration desfaseZona = desfaseZonaDistribuidor});
String textoVencimiento(Pedido p, {required DateTime ahora, Duration desfaseZona = desfaseZonaDistribuidor});
String textoMetodo(MetodoPago m); // 'Efectivo' | 'Yape / Plin' | 'Transferencia'

// cuenta_repositorio.dart
typedef PagoRecibido = ({Pago pago, int numeroPedido});
const tamanoPaginaPagos = 30;
abstract interface class CuentaRepositorio {
  Future<List<Pedido>> pedidosConSaldo({required String distribuidorId, required String clienteId});
  Future<List<PagoRecibido>> pagos({required String distribuidorId, required String clienteId,
    required int desde, int cantidad = tamanoPaginaPagos});
  Future<List<Pago>> pagosDePedido({required String distribuidorId, required String pedidoId});
}

// cuenta_providers.dart
cuentaRepositorioProvider
estadoCuentaProvider            // Future<EstadoCuentaDe>, autoDispose, sinReintentos; lleva distribuidorId + clienteId
({AsyncValue<..> lectura, EstadoCuenta? estado}) observarEstadoCuenta(WidgetRef ref);
listaPagosProvider              // AsyncNotifier paginado como listaPedidosProvider: pagos, hayMas, cargarMas() que descarta ids repetidos y resultados obsoletos
pagosDePedidoProvider(pedidoId) // Future<List<Pago>>, autoDispose, sinReintentos

// rutas.dart
static const String pagos = '$perfil/pagos';
```

Reglas (los tests las fijan; valores del spec §3):
- `calcularEstadoCuenta` ignora pedidos `cancelado` o con saldo 0 aunque lleguen.
- Deuda = saldo de `entregado`; vencido = saldo de `entregado` + `credito` + `venceEn` < hoy (fecha en la zona); por pagar al recibir = saldo de no entregados a `contado`; crédito usado = saldo de pedidos a `credito`; límite y disponible solo con `bodega.creditoHabilitado` y límite no nulo.
- Orden de `porPagar`: vencidos primero; luego por `venceEn` ascendente (nulos al final); luego `creadoEn` ascendente.
- `textoVencimiento`: los textos exactos del spec §3. "Vence 5 dic" usa las abreviaturas de mes de `fechas.dart`.
- `pedidosConSaldo`: `.neq('estado','cancelado')`, `.gt('saldo_pendiente_centimos', 0)`, por distribuidor y bodega, `order('creado_en').order('id')`, paginado de 1000 con `range`.
- `pagos`: `select('*, pedido:pedidos(numero)')`, por distribuidor y bodega (`cliente_id`), `order('creado_en', ascending: false).order('id', ascending: false)`, `range(desde, desde + cantidad - 1)`.
- `pagosDePedido`: por `distribuidor_id` y `pedido_id`, `order('creado_en')`.
- Extrae los filtros/columnas de cada consulta a funciones o constantes que un test pueda fijar (como `parametrosCompletarDatosNegocio`), porque los dobles no detectan un nombre de columna equivocado.
- Pantalla según spec §5.1; fila "Pagos y deuda" en Perfil según §5.2, solo para el rol cliente; ruta dentro de la pestaña Perfil.

- [ ] **Step 1: Tests de dominio que fallan** (`estado_cuenta_test.dart`): cada suma con una mezcla de pedidos (entregado contado, entregado crédito vencido, entregado crédito por vencer, recibido contado, confirmado crédito, cancelado con saldo, entregado con saldo 0); bodega sin crédito → límite y disponible nulos; crédito sin límite → disponible nulo sin excepción; orden de `porPagar`; cada texto de `textoVencimiento` incluyendo "Vence hoy", "Vencido hace 1 día", "Vencido hace 3 días" y **`ahora = 2026-12-06T02:00Z` con `venceEn = 2026-12-05` → "Vence hoy"**; `textoMetodo`; `alDia`.
- [ ] **Step 2:** `cd apps/app_movil && flutter test test/pagos` → fallan. Implementa dominio. Verde.
- [ ] **Step 3: Tests de capa de datos y providers que fallan:** parámetros/filtros de las tres consultas; `estadoCuentaProvider` usa la identidad de la membresía activa; `observarEstadoCuenta` no expone el estado de otra identidad mientras carga la nueva; `listaPagosProvider` pagina, `cargarMas` no duplica un id repetido, descarta un resultado que llega tras un refresco o cambio de identidad, y conserva la lista si falla.
- [ ] **Step 4:** Implementa repositorio y providers; `dart run melos run gen`; verde.
- [ ] **Step 5: Tests de pantalla que fallan** (`pagos_screen_test.dart`): resumen con deuda, vencido en rojo y por pagar al recibir; fila de crédito con límite/usado/disponible solo con crédito habilitado; lista por pagar con saldo, total, pagado (= total − saldo) y texto de vencimiento; tocar un pedido navega a `/pedidos/<id>`; pagos con fecha, "Pedido #N", monto, método y referencia; **pago anulado tachado con "Anulado"**; "Cargar más" solo con `hayMas`; vacío "Estás al día" y "Aún no tienes pagos registrados"; error con "Reintentar"; **al cambiar de distribuidor no se muestran cifras del anterior**. En `perfil_screen_test.dart` (agregar): la fila "Pagos y deuda" aparece para el cliente con el monto si deuda > 0 y navega a `/perfil/pagos`; el repartidor no la ve. En `destino_test.dart`: un repartidor en `/perfil/pagos` va a `/repartidor`.
- [ ] **Step 6:** Implementa la pantalla, la ruta y la fila de Perfil.
- [ ] **Step 7:** Verificación global y commit `feat(app_movil): pantalla de pagos y deuda`.

---

### Task 2: Tarjeta en Inicio, pagos en el detalle del pedido y contrato

**Files:**
- Modify: `lib/src/features/inicio/presentation/inicio_screen.dart`, `lib/src/features/pedidos/presentation/detalle_pedido_screen.dart`, `lib/src/features/pedidos/presentation/pedidos_providers.dart` (`invalidarTrasPedido`), `docs/contrato.md` (§7)
- Test: `test/inicio/inicio_screen_test.dart`, `test/pedidos/detalle_pedido_screen_test.dart`, el test existente de `invalidarTrasPedido` si lo hay (o uno nuevo en `test/pedidos/`)

**Interfaces:**
- Consumes (Tarea 1): `observarEstadoCuenta`, `estadoCuentaProvider`, `listaPagosProvider`, `pagosDePedidoProvider`, `textoMetodo`, `AppRutas.pagos`.

Reglas:
- Inicio: tarjeta "Debes S/ X" (y "S/ Y vencido" en rojo si > 0) solo si la deuda vigente es > 0; mientras carga, si falla o con otra identidad no se pinta nada; tocarla va a `AppRutas.pagos`. Ubícala junto a las tarjetas de resumen existentes sin romper su diseño.
- Detalle del pedido: sección "Pagos" (solo si hay alguno) con fecha (`fechaCorta`), método, referencia si existe y monto; anulados tachados con "Anulado". Si la lectura falla, la sección no se muestra (el resto del detalle sigue). Se relee al refrescar el detalle.
- `invalidarTrasPedido` invalida también `estadoCuentaProvider` y `listaPagosProvider`.
- `docs/contrato.md` §7: subsección "Pagos y deuda" con las definiciones del spec §3 y las tres lecturas del spec §5.3.

- [ ] **Step 1: Tests que fallan:** Inicio muestra la tarjeta con deuda > 0 y el vencido en rojo, no la muestra con deuda 0, ni mientras carga, ni con error, y tocarla navega a `/perfil/pagos`; detalle muestra la sección "Pagos" con un pago normal y uno anulado tachado, y no la muestra sin pagos ni con error; `invalidarTrasPedido` relee el estado de cuenta.
- [ ] **Step 2:** Rojo → implementa → verde.
- [ ] **Step 3:** Actualiza `docs/contrato.md`.
- [ ] **Step 4:** Verificación global y commit `feat(app_movil): deuda en inicio y pagos en el detalle del pedido`.
