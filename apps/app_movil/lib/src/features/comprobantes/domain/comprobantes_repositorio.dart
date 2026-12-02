import 'package:core/core.dart';

import 'foto_comprobante.dart';

/// Comprobantes de pago de la bodega (`docs/contrato.md`, migración 10). La
/// app sube la foto y avisa el pago con `enviar_comprobante_pago`; nunca
/// escribe la tabla. Quien confirma o rechaza es el distribuidor.
abstract interface class ComprobantesRepositorio {
  /// Los comprobantes enviados por el pedido [pedidoId], del más reciente al
  /// más antiguo.
  Future<List<ComprobantePago>> dePedido(String pedidoId);

  /// Sube [foto] al bucket privado `comprobantes`, a la carpeta de la bodega
  /// (`<distribuidorId>/<clienteId>/`), con el nombre [nombre] (sin
  /// extensión). Devuelve la ruta para [enviar].
  Future<String> subirFoto({
    required String distribuidorId,
    required String clienteId,
    required String nombre,
    required FotoComprobante foto,
  });

  /// Avisa el pago con `enviar_comprobante_pago` y devuelve el id del
  /// comprobante. Lanza `PostgrestException` si la base lo rechaza.
  Future<String> enviar({
    required String pedidoId,
    required int montoCentimos,
    required MetodoPago metodo,
    required String imagenRuta,
    String? numeroOperacion,
  });
}
