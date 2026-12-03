import 'package:core/core.dart';

/// Un comprobante de pago que espera revisión, con lo necesario para ubicar
/// su pedido sin leerlo entero.
class ComprobantePorRevisar {
  const ComprobantePorRevisar({
    required this.comprobante,
    required this.numeroPedido,
    required this.estadoPedido,
    required this.saldoPendienteCentimos,
  });

  final ComprobantePago comprobante;
  final int numeroPedido;
  final EstadoPedido estadoPedido;

  /// Lo que falta cobrar del pedido ahora.
  final int saldoPendienteCentimos;
}

/// Si el comprobante se puede aprobar: está en revisión y al pedido todavía
/// se le puede cobrar. A un pedido cancelado o ya pagado solo queda
/// rechazarle el comprobante.
bool sePuedeAprobar(ComprobantePago comprobante, Pedido pedido) =>
    comprobante.estado == EstadoComprobante.pendiente &&
    pedido.estado != EstadoPedido.cancelado &&
    pedido.saldoPendienteCentimos > 0;

/// Monto que se propone al aprobar: lo que dijo la bodega, sin pasar de lo
/// que falta cobrar (pudo entrar otro pago mientras tanto).
int montoPropuesto(ComprobantePago comprobante, Pedido pedido) =>
    comprobante.montoCentimos > pedido.saldoPendienteCentimos
    ? pedido.saldoPendienteCentimos
    : comprobante.montoCentimos;

/// Los comprobantes de un pedido en el orden en que conviene verlos: el que
/// espera revisión primero y después del más nuevo al más antiguo.
List<ComprobantePago> ordenarComprobantes(List<ComprobantePago> comprobantes) {
  int peso(ComprobantePago c) =>
      c.estado == EstadoComprobante.pendiente ? 0 : 1;
  return [...comprobantes]..sort((a, b) {
    final porEstado = peso(a).compareTo(peso(b));
    return porEstado != 0 ? porEstado : b.creadoEn.compareTo(a.creadoEn);
  });
}
