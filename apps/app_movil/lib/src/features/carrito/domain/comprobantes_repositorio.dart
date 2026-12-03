import 'dart:typed_data';

/// Sube los comprobantes de pago de una bodega.
abstract interface class ComprobantesRepositorio {
  /// Sube la imagen al bucket privado `comprobantes`, en la carpeta de la
  /// bodega [clienteId] de [distribuidorId], y devuelve su ruta: es lo que
  /// `crear_pedido` recibe en `p_comprobante_ruta`.
  Future<String> subir({
    required String distribuidorId,
    required String clienteId,
    required Uint8List bytes,
    required String extension,
    required String tipoMime,
  });
}
