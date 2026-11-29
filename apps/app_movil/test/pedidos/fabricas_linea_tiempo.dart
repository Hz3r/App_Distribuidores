import 'package:core/core.dart';

/// Pedido y eventos para las pruebas de la línea de tiempo y de la pantalla
/// "Pedido enviado".

PedidoEvento evento(
  EstadoPedido nuevo, {
  EstadoPedido? anterior,
  required DateTime creadoEn,
  String? nota,
}) => PedidoEvento(
  id: 'e-${nuevo.name}-${creadoEn.microsecondsSinceEpoch}',
  distribuidorId: 'd1',
  pedidoId: 'ped-1',
  estadoAnterior: anterior,
  estadoNuevo: nuevo,
  nota: nota,
  creadoEn: creadoEn,
);

Pedido pedidoConEventos({
  String id = 'ped-1',
  int numero = 1043,
  EstadoPedido estado = EstadoPedido.recibido,
  DespachoPedido despacho = DespachoPedido.reparto,
  String? direccion = 'Av. Los Olivos 123, Comas',
  CondicionPago condicion = CondicionPago.contado,
  MetodoPago? metodo = MetodoPago.efectivo,
  int total = 15290,
  String? motivo,
  DateTime? creadoEn,
  List<PedidoEvento> eventos = const [],
  List<PedidoItem> items = const [],
}) => Pedido(
  id: id,
  distribuidorId: 'd1',
  numero: numero,
  clienteId: 'cn-d1',
  estado: estado,
  despacho: despacho,
  direccionEntrega: direccion,
  totalCentimos: total,
  condicionPago: condicion,
  metodoPago: metodo,
  estadoPago: EstadoPago.pendiente,
  saldoPendienteCentimos: total,
  motivoCancelacion: motivo,
  claveIdempotencia: 'clave-$id',
  creadoEn: creadoEn ?? DateTime.utc(2026, 11, 26, 15, 24),
  items: items,
  eventos: eventos,
);

PedidoItem itemPedido(
  String presentacionId, {
  required int cantidad,
  String nombre = 'Cerveza Rubia 630 ml',
  String presentacion = 'Caja x 12',
  int precio = 6290,
}) => PedidoItem(
  id: 'i-$presentacionId',
  distribuidorId: 'd1',
  pedidoId: 'ped-1',
  presentacionId: presentacionId,
  productoId: 'prod-$presentacionId',
  nombreProducto: nombre,
  nombrePresentacion: presentacion,
  factor: 12,
  cantidad: cantidad,
  precioUnitarioCentimos: precio,
  subtotalCentimos: precio * cantidad,
  creadoEn: DateTime.utc(2026, 11, 26, 15, 24),
);
