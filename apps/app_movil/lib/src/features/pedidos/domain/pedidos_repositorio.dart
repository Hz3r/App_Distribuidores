import 'package:core/core.dart';

/// Una línea del pedido que se envía: cuántas unidades de una presentación.
typedef ItemPedido = ({String presentacionId, int cantidad});

/// Crea y lee pedidos de una bodega. Los pedidos solo se crean con la
/// función `crear_pedido` de la base: la app nunca escribe sus tablas.
abstract interface class PedidosRepositorio {
  /// Crea el pedido con `crear_pedido` y devuelve su id. La base protege el
  /// stock y los precios; repetir la misma [claveIdempotencia] devuelve el
  /// mismo pedido en vez de crear otro. [nota] en blanco se envía como
  /// `null`.
  Future<String> crear({
    required String distribuidorId,
    required List<ItemPedido> items,
    required String claveIdempotencia,
    required DespachoPedido despacho,
    required CondicionPago condicion,
    required MetodoPago metodo,
    String? nota,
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
}
