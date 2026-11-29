import 'package:core/core.dart';

/// Constructores auxiliares de pedidos con saldo, pagos y bodegas para las
/// pruebas de "Pagos y deuda".

Pedido pedidoConSaldo(
  String id, {
  int numero = 1,
  EstadoPedido estado = EstadoPedido.entregado,
  CondicionPago condicion = CondicionPago.contado,
  int total = 10000,
  int? saldo,
  DateTime? venceEn,
  int? plazo,
  DateTime? creadoEn,
  String distribuidorId = 'd1',
  String clienteId = 'cn-d1',
}) => Pedido(
  id: id,
  distribuidorId: distribuidorId,
  numero: numero,
  clienteId: clienteId,
  estado: estado,
  despacho: DespachoPedido.reparto,
  totalCentimos: total,
  condicionPago: condicion,
  estadoPago: EstadoPago.pendiente,
  saldoPendienteCentimos: saldo ?? total,
  plazoCreditoDias: plazo,
  venceEn: venceEn,
  claveIdempotencia: 'clave-$id',
  creadoEn: creadoEn ?? DateTime.utc(2026, 11, 1).add(Duration(hours: numero)),
);

Pago pagoDePrueba(
  String id, {
  String pedidoId = 'ped-1',
  int monto = 8000,
  MetodoPago metodo = MetodoPago.billeteraDigital,
  String? referencia,
  DateTime? anuladoEn,
  DateTime? creadoEn,
  String distribuidorId = 'd1',
  String clienteId = 'cn-d1',
}) => Pago(
  id: id,
  distribuidorId: distribuidorId,
  pedidoId: pedidoId,
  clienteId: clienteId,
  montoCentimos: monto,
  metodo: metodo,
  referencia: referencia,
  anuladoEn: anuladoEn,
  creadoEn: creadoEn ?? DateTime.utc(2026, 11, 18, 14, 10),
);

/// Una bodega con crédito habilitado y [limite] (puede ser `null`).
ClienteNegocio bodegaConCredito({int? limite = 100000}) => ClienteNegocio(
  id: 'cn-d1',
  distribuidorId: 'd1',
  nombreNegocio: 'Bodega Don Pepe',
  activo: true,
  creadoEn: DateTime.utc(2026),
  creditoHabilitado: true,
  limiteCreditoCentimos: limite,
  plazoCreditoDias: 15,
);

ClienteNegocio bodegaSinCredito() => bodegaConCredito().copyWith(
  creditoHabilitado: false,
  limiteCreditoCentimos: null,
  plazoCreditoDias: null,
);
