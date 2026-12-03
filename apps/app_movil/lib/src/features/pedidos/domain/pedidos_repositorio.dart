import 'package:core/core.dart';

/// Una línea del pedido que se envía: cuántas unidades de una presentación.
typedef ItemPedido = ({String presentacionId, int cantidad});

/// Pedidos que trae cada página de "Mis pedidos".
const tamanoPaginaPedidos = 30;

/// Crea y lee pedidos de una bodega. Los pedidos solo se crean con la
/// función `crear_pedido` de la base: la app nunca escribe sus tablas.
abstract interface class PedidosRepositorio {
  /// Crea el pedido con `crear_pedido` y devuelve su id. La base protege el
  /// stock y los precios; repetir la misma [claveIdempotencia] devuelve el
  /// mismo pedido en vez de crear otro. [nota] en blanco se envía como
  /// `null`. [direccionEntregaId] es la dirección elegida entre las de la
  /// bodega (`null`: la del negocio) y [comprobanteRuta], la ruta del
  /// comprobante de pago ya subido (`null`: sin comprobante).
  Future<String> crear({
    required String distribuidorId,
    required List<ItemPedido> items,
    required String claveIdempotencia,
    required DespachoPedido despacho,
    required CondicionPago condicion,
    required MetodoPago metodo,
    String? nota,
    String? direccionEntregaId,
    String? comprobanteRuta,
  });

  /// Id del pedido de la bodega [clienteId] con esa [claveIdempotencia];
  /// `null` si no existe.
  Future<String?> idPorClave({
    required String distribuidorId,
    required String clienteId,
    required String claveIdempotencia,
  });

  /// El pedido [id] de la bodega con sus `items` y `eventos`; `null` si no
  /// existe o no es de esa bodega.
  Future<Pedido?> porId({
    required String distribuidorId,
    required String clienteId,
    required String id,
  });

  /// Una página de pedidos de la bodega [clienteId], del más reciente al más
  /// antiguo, con sus `items` (sin `eventos`): [cantidad] pedidos a partir
  /// del [desde]-ésimo. Con [estados] solo trae pedidos en alguno de ellos
  /// (el filtro va en la consulta); `null` o vacío no filtra.
  Future<List<Pedido>> listar({
    required String distribuidorId,
    required String clienteId,
    Set<EstadoPedido>? estados,
    required int desde,
    int cantidad = tamanoPaginaPedidos,
  });

  /// Cancela el pedido [pedidoId] con `cambiar_estado_pedido`. [motivo] es
  /// obligatorio. Lanza `PostgrestException` si la base lo rechaza
  /// (`P0006`: el pedido ya no se puede cancelar).
  Future<void> cancelar({required String pedidoId, required String motivo});
}
