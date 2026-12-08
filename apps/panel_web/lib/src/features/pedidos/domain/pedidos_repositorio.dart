import 'package:core/core.dart';

import 'comprobantes.dart';
import 'flujo_pedido.dart';

/// Una línea de un pedido nuevo.
class LineaPedido {
  const LineaPedido({required this.presentacionId, required this.cantidad});

  final String presentacionId;
  final int cantidad;
}

/// Pedido que el distribuidor toma a nombre de un cliente (por teléfono o
/// en persona). Los precios, la lista y el crédito los aplica la BD según
/// el cliente, no según quién lo registra.
class NuevoPedido {
  const NuevoPedido({
    required this.clienteId,
    required this.lineas,
    required this.condicionPago,
    required this.claveIdempotencia,
    this.despacho = DespachoPedido.reparto,
    this.metodoPago,
    this.nota,
    this.direccionEntregaId,
  });

  final String clienteId;
  final List<LineaPedido> lineas;
  final CondicionPago condicionPago;

  /// Se le lleva a su tienda o pasa a recogerlo.
  final DespachoPedido despacho;

  /// Se genera una vez por intento de pedido y se reutiliza al reintentar:
  /// así un doble clic o un reintento no crea dos pedidos.
  final String claveIdempotencia;

  /// Cómo piensa pagar el cliente (solo informativo).
  final MetodoPago? metodoPago;
  final String? nota;

  /// Dirección adicional del cliente a la que se lleva el pedido
  /// (`direcciones_entrega`). Null: la dirección del negocio.
  final String? direccionEntregaId;
}

/// Por qué falló una operación de pedidos o pagos.
enum MotivoErrorPedidos {
  /// El rol no puede hacerlo, o el recurso es de otro distribuidor.
  sinPermiso,

  /// El pedido o el pago ya no existe o no se puede ver.
  noEncontrado,

  /// No alcanza la disponibilidad de algún producto.
  sinDisponibilidad,

  /// El distribuidor está suspendido o el cliente está inactivo.
  noPuedePedir,

  /// Crédito no habilitado, tope excedido o deuda vencida.
  credito,

  /// La operación no vale para el estado actual: transición inválida,
  /// cancelar con pagos sin anular, pagar un pedido cancelado, pago ya
  /// anulado.
  estadoNoPermite,

  /// Dato que la base de datos rechazó (por ejemplo, un pago mayor al
  /// saldo).
  datoInvalido,

  /// Red, servicio caído u otro fallo.
  desconocido,
}

class ErrorPedidos implements Exception {
  const ErrorPedidos(this.motivo, {this.detalle});

  final MotivoErrorPedidos motivo;

  /// Mensaje de la base de datos, si ayuda (nombra el producto sin stock).
  final String? detalle;

  @override
  String toString() => 'ErrorPedidos(${motivo.name})';
}

/// Qué buscar en los pedidos: un número exacto o los clientes cuyo nombre
/// coincide (los dos se combinan con "o").
class BusquedaPedidos {
  const BusquedaPedidos({this.numero, this.clienteIds = const []});

  final int? numero;
  final List<String> clienteIds;

  /// Nada puede coincidir: no hace falta preguntarle a la base de datos.
  bool get sinCoincidencias => numero == null && clienteIds.isEmpty;
}

/// Una tanda de pedidos y si quedan más después de ella.
class PaginaPedidos {
  const PaginaPedidos(this.pedidos, {required this.hayMas});

  final List<Pedido> pedidos;
  final bool hayMas;
}

/// Pedidos y pagos de un distribuidor. Todo se escribe con las funciones
/// del contrato. Las operaciones que fallan lanzan [ErrorPedidos].
abstract interface class PedidosRepositorio {
  /// Cuántos pedidos hay en cada etapa (los cuenta la base de datos).
  Future<Map<GrupoPedidos, int>> contarPorGrupo(String distribuidorId);

  /// Pedidos de la etapa [grupo] con sus líneas y eventos, del más nuevo al
  /// más antiguo: [cantidad] a partir de la posición [desde]. Con
  /// [busqueda], solo los que coinciden (en todo el historial, no solo en
  /// lo ya cargado).
  Future<PaginaPedidos> listarPagina(
    String distribuidorId, {
    required GrupoPedidos grupo,
    required int desde,
    required int cantidad,
    BusquedaPedidos? busqueda,
  });

  /// Un pedido con sus líneas y eventos, o null si no existe o no se ve.
  Future<Pedido?> leerPedido(String pedidoId);

  /// Todos los pedidos creados desde [desde], del más nuevo al más antiguo,
  /// **sin** líneas ni eventos (para resúmenes). Los trae por páginas;
  /// tope: 10 000 pedidos.
  Future<List<Pedido>> listarPedidosDesde(
    String distribuidorId,
    DateTime desde,
  );

  /// Pedidos creados en `[desde, hasta)` **con sus líneas**, del más antiguo
  /// al más nuevo (para reportes y exportaciones). Los trae por páginas, así
  /// que no se corta en el tope de filas de la API; tope total: 10 000.
  Future<List<Pedido>> listarPedidosEntre(
    String distribuidorId,
    DateTime desde,
    DateTime hasta,
  );

  /// Pagos de un pedido, anulados incluidos, del más antiguo al más nuevo.
  Future<List<Pago>> listarPagos(String pedidoId);

  /// Pedidos no cancelados que tienen saldo por cobrar, **sin** líneas ni
  /// eventos: de aquí sale lo que debe cada cliente.
  Future<List<Pedido>> listarConSaldo(String distribuidorId);

  /// Todos los pedidos de un cliente, cancelados incluidos, del más nuevo
  /// al más antiguo, **con** sus líneas y sin eventos (para su ficha).
  /// Tope: 10 000.
  Future<List<Pedido>> listarPedidosDeCliente(String clienteId);

  /// Los pagos más recientes de un cliente (hasta [limite]), anulados
  /// incluidos, del más nuevo al más antiguo.
  Future<List<Pago>> listarPagosDeCliente(String clienteId, {int limite = 100});

  /// `crear_pedido` a nombre del cliente. Devuelve el id del pedido.
  Future<String> crearPedido(String distribuidorId, NuevoPedido pedido);

  /// `cambiar_estado_pedido`. Cancelar exige [nota].
  Future<void> cambiarEstado(
    String pedidoId,
    EstadoPedido estado, {
    String? nota,
  });

  /// `registrar_pago`: pago total o parcial, hasta el saldo.
  Future<void> registrarPago({
    required String pedidoId,
    required int montoCentimos,
    required MetodoPago metodo,
    String? referencia,
  });

  /// `anular_pago` (solo admin). Devuelve el monto al saldo.
  Future<void> anularPago(String pagoId, String motivo);

  /// Comprobantes de pago que esperan revisión, del más antiguo al más
  /// nuevo (el que más lleva esperando, primero). Tope: 200.
  Future<List<ComprobantePorRevisar>> listarComprobantesPendientes(
    String distribuidorId,
  );

  /// Todos los comprobantes que la bodega envió por un pedido.
  Future<List<ComprobantePago>> listarComprobantes(String pedidoId);

  /// Dirección temporal para ver la foto de un comprobante (el bucket es
  /// privado). Vence en una hora.
  Future<String> urlComprobante(String imagenRuta);

  /// `aprobar_comprobante_pago`: registra el pago y baja el saldo. Con
  /// [montoCentimos] se corrige lo que dijo la bodega.
  Future<void> aprobarComprobante(String comprobanteId, {int? montoCentimos});

  /// `rechazar_comprobante_pago`. La bodega lee el [motivo].
  Future<void> rechazarComprobante(String comprobanteId, String motivo);
}
