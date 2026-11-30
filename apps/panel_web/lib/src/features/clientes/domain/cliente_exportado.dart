/// Un cliente tal como va al Excel de Clientes: textos ya listos y montos
/// en céntimos.
class ClienteExportado {
  const ClienteExportado({
    required this.nombre,
    required this.estado,
    required this.pago,
    this.documento,
    this.encargado,
    this.telefono,
    this.direccion,
    this.referencia,
    this.limiteCreditoCentimos,
    this.plazoCreditoDias,
    this.ultimoPedido,
    this.comprasAnioCentimos = 0,
    this.pedidosAnio = 0,
    this.debeCentimos = 0,
    this.vencidoCentimos = 0,
  });

  final String nombre;

  /// "Ya entra", "Invitado", "Sin invitar" o "Inactivo".
  final String estado;

  /// "Contado" o "Crédito".
  final String pago;
  final String? documento;
  final String? encargado;
  final String? telefono;
  final String? direccion;
  final String? referencia;
  final int? limiteCreditoCentimos;
  final int? plazoCreditoDias;
  final DateTime? ultimoPedido;
  final int comprasAnioCentimos;
  final int pedidosAnio;
  final int debeCentimos;
  final int vencidoCentimos;
}
