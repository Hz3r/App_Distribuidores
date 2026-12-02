import 'package:core/core.dart';

/// Avisos de pago de la bodega (`docs/contrato.md`, migración 11): los
/// comprobantes que envió por un pedido y el envío de uno nuevo con
/// `enviar_comprobante_pago`. La app nunca escribe la tabla; quien confirma o
/// rechaza es el distribuidor.
///
/// La foto la sube antes el `ComprobantesRepositorio` del carrito, al mismo
/// bucket `comprobantes`.
abstract interface class AvisosPagoRepositorio {
  /// Los comprobantes enviados por el pedido [pedidoId], del más reciente al
  /// más antiguo.
  Future<List<ComprobantePago>> dePedido(String pedidoId);

  /// Avisa el pago con `enviar_comprobante_pago` y devuelve el id del
  /// comprobante. [imagenRuta] es la ruta de la foto ya subida. Lanza
  /// `PostgrestException` si la base lo rechaza.
  Future<String> enviar({
    required String pedidoId,
    required int montoCentimos,
    required MetodoPago metodo,
    required String imagenRuta,
    String? numeroOperacion,
  });
}
