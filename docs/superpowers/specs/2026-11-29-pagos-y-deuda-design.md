# Pagos y deuda (app móvil, rol cliente)

Fecha: 2026-11-29 · Rama: `app_movil` · Área: `apps/app_movil` (Hz3r)

## 1. Intención

La bodega ya compra desde la app, pero no sabe cuánto debe ni qué pagos le registró el
distribuidor. Esta pantalla se lo muestra. Es solo lectura: los pagos los sigue registrando el
distribuidor (panel) o el repartidor. Aprobado por Hz3r: "solo ver lo que debe, sin tocar la base".

## 2. Metas, no metas y anti-metas

**Metas:** ver la deuda total y la vencida, el crédito (límite, usado, disponible), los pedidos
por pagar con su vencimiento, los pagos recibidos y los pagos de cada pedido.

**No metas:** registrar o avisar pagos, subir capturas, cambios en `supabase/`,
`packages/core` o `apps/panel_web`, notificaciones de vencimiento, nada para el repartidor.

**Anti-metas:** mostrar una deuda o un crédito disponible distinto del que la base usa al
aceptar un pedido; mostrar datos de otra bodega o distribuidor tras cambiar de cuenta.

## 3. Definiciones (céntimos enteros)

Sobre los pedidos de la bodega con `estado != cancelado` y `saldo_pendiente_centimos > 0`:

- **Deuda** = suma del saldo de los pedidos `entregado` (contado o crédito).
- **Vencido** = suma del saldo de los pedidos `entregado`, a crédito, con `vence_en` anterior a hoy
  (fecha de hoy en la zona del distribuidor, `desfaseZonaDistribuidor`).
- **Por pagar al recibir** = suma del saldo de los pedidos no entregados a **contado**.
- **Crédito usado** = suma del saldo de los pedidos a **crédito** (entregados o no). Es la misma
  regla de `crear_pedido` y de `CreditoRepositorio.deuda`.
- **Crédito disponible** = `creditoDisponible(bodega, usado)` (función ya existente en
  `features/carrito/domain/opciones_pedido.dart`). Solo si la bodega tiene crédito habilitado.
  **Crédito bloqueado:** `crear_pedido` rechaza todo pedido a crédito mientras la bodega tenga un
  pedido a crédito vencido, aunque el límite alcance. Con crédito habilitado y vencido > 0 el
  crédito está bloqueado y el disponible es `0`. Pagos y deuda lo dice en rojo ("Crédito
  bloqueado por deuda vencida"); el carrito muestra "Bloqueado por deuda vencida" en la opción
  "Crédito" y no deja confirmar a crédito, y el envío revalida con la misma regla.

Texto de vencimiento de un pedido por pagar:
- no entregado → `'Por pagar al recibir'` (contado) o `'Vence al entregar + N días'` (crédito, N =
  `plazo_credito_dias`; si es nulo, `'A crédito'`);
- entregado a contado → `'Pago pendiente'`;
- entregado a crédito: `vence_en` futuro → `'Vence 5 dic'`; igual a hoy → `'Vence hoy'`; pasado →
  `'Vencido hace 1 día'` / `'Vencido hace N días'`; sin `vence_en` → `'A crédito'`.

## 4. Enfoques

1. **Pantalla dentro de Perfil + tarjeta en Inicio (elegido).** Sin pestaña nueva: la barra ya
   tiene cinco.
2. Pestaña propia "Pagos": descartado, desplaza otra pestaña.
3. Solo una sección dentro de "Mis pedidos": descartado, no da el total ni los pagos.

## 5. Diseño

### 5.1 Pantalla "Pagos y deuda" (`/perfil/pagos`, con barra inferior)

```
← Pagos y deuda
┌──────────────────────────────────────────┐
│ Debes            S/ 320.00               │
│ Vencido          S/ 120.00   (rojo)      │
│ Por pagar al recibir  S/ 62.90           │
│ Crédito  Límite S/ 1,000 · Usado S/ 382.90│
│          Disponible S/ 617.10            │
└──────────────────────────────────────────┘
Pedidos por pagar
  Pedido #1042 · 18 nov       Saldo S/ 120.00
  Total S/ 200.00 · Pagado S/ 80.00
  Vencido hace 3 días (rojo)                >
Pagos recibidos
  18 nov · 9:10 a.m.   Pedido #1042   S/ 80.00
  Yape / Plin · Ref. 123456
  (anulado: tachado + "Anulado")
  [Cargar más]
```

- Pedidos por pagar: vencidos primero, luego por `vence_en` ascendente, luego por fecha de
  creación ascendente. Tocar uno abre `/pedidos/:id`.
- Crédito: la fila solo aparece con crédito habilitado.
- Pagos recibidos: más reciente primero, de 30 en 30 con "Cargar más" (mismo patrón que Mis
  pedidos), con el número de pedido. Método: Efectivo, Yape / Plin, Transferencia. Referencia si
  existe. Anulados tachados con la etiqueta "Anulado" (no suman nada en ningún total: los totales
  salen de los saldos de `pedidos`).
- Vacíos: sin deuda ni pedidos por pagar → "Estás al día" ; sin pagos → "Aún no tienes pagos
  registrados".
- Deslizar para refrescar; se relee al entrar.
- Errores: mensaje y "Reintentar", como el resto de la app.

### 5.2 Accesos

- **Perfil (cliente):** fila "Pagos y deuda" (con el monto de la deuda a la derecha si es > 0),
  antes de "Direcciones de entrega".
- **Inicio:** tarjeta "Debes S/ X" (y "S/ Y vencido" en rojo si > 0), solo si la deuda > 0. Toca →
  `/perfil/pagos`. Mientras carga o si falla, no se muestra (el inicio no pinta errores por ella).
- **Detalle del pedido:** sección "Pagos" con los pagos de ese pedido (fecha, método, monto,
  anulados tachados) si tiene alguno.
- El repartidor no ve nada de esto; `/perfil/pagos` ya lo redirige `destino.dart`.

### 5.3 Datos

- Pedidos con saldo: `pedidos` con `distribuidor_id`, `cliente_id`, `estado <> 'cancelado'`,
  `saldo_pendiente_centimos > 0`, paginado de 1000 en 1000 con orden estable.
- Pagos: `pagos` con `distribuidor_id` y `cliente_id`, orden `creado_en desc, id desc`, con el
  número de pedido embebido (`pedido:pedidos(numero)`).
- Pagos de un pedido: `pagos` con `pedido_id` (y distribuidor), orden `creado_en asc`.
- RLS ya deja al cliente leer los pedidos y pagos de su bodega. Toda lectura lleva distribuidor +
  bodega y la pantalla descarta datos de otra identidad.
- Tras un pedido nuevo, una cancelación (o una cancelación rechazada) o un refresco (Pagos,
  Inicio, detalle del pedido), se invalida el estado de cuenta, los pagos y la deuda a crédito del
  carrito (`invalidarCuenta`). El provider guarda los pedidos tal como se leyeron; el vencido, el
  orden y los textos se calculan al mostrar, con una misma hora.

## 6. Qué queda al constructor

Estructura de archivos dentro de `features/pagos/`, estilos según `tema_app.dart`, y la sección de
`docs/contrato.md` §7 que describe estas lecturas.
