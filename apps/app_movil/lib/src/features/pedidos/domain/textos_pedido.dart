import 'package:core/core.dart';

/// Texto del estado de un pedido para la bodega.
String etiquetaEstadoPedido(EstadoPedido estado) => switch (estado) {
  EstadoPedido.recibido => 'Pendiente',
  EstadoPedido.confirmado => 'Confirmado',
  EstadoPedido.enCamino => 'En camino',
  EstadoPedido.listoRecojo => 'Listo para recoger',
  EstadoPedido.entregado => 'Entregado',
  EstadoPedido.cancelado => 'Cancelado',
};

/// Estado del pago de un pedido: "Pendiente", "Pago parcial" o "Pagado".
String etiquetaEstadoPago(EstadoPago estado) => switch (estado) {
  EstadoPago.pendiente => 'Pendiente',
  EstadoPago.parcial => 'Pago parcial',
  EstadoPago.pagado => 'Pagado',
};

/// "Reparto a {dirección}", "Reparto" (sin dirección) o "Recojo en tienda".
String textoEntrega(Pedido pedido) {
  if (pedido.despacho == DespachoPedido.recojo) return 'Recojo en tienda';
  final direccion = pedido.direccionEntrega?.trim() ?? '';
  return direccion.isEmpty ? 'Reparto' : 'Reparto a $direccion';
}

/// "Contado · Efectivo", "Crédito · Yape / Plin"…; sin método, solo la
/// condición.
String textoPago(Pedido pedido) {
  final condicion = switch (pedido.condicionPago) {
    CondicionPago.contado => 'Contado',
    CondicionPago.credito => 'Crédito',
  };
  final metodo = switch (pedido.metodoPago) {
    MetodoPago.efectivo => 'Efectivo',
    MetodoPago.billeteraDigital => 'Yape / Plin',
    MetodoPago.transferencia => 'Transferencia',
    null => null,
  };
  return metodo == null ? condicion : '$condicion · $metodo';
}

/// Unidades del pedido: la suma de las cantidades de sus líneas.
int unidadesDe(Pedido pedido) =>
    pedido.items.fold(0, (suma, item) => suma + item.cantidad);
