import 'dart:typed_data';

/// De dónde sale la foto del comprobante.
enum OrigenFoto { camara, galeria }

/// Tamaño máximo de la foto: el del bucket `comprobantes` (5 MB).
const maxBytesFoto = 5 * 1024 * 1024;

/// La foto de un comprobante lista para subir.
class FotoComprobante {
  const FotoComprobante({required this.bytes, required this.extension});

  final Uint8List bytes;

  /// `jpg`, `png` o `webp`: los formatos que acepta el bucket.
  final String extension;

  /// Tipo de contenido con el que se sube.
  String get tipoContenido => switch (extension) {
    'png' => 'image/png',
    'webp' => 'image/webp',
    _ => 'image/jpeg',
  };
}

/// La foto elegida no sirve como comprobante. [mensaje] es para la persona.
class FotoNoValida implements Exception {
  const FotoNoValida(this.mensaje);

  final String mensaje;

  @override
  String toString() => 'FotoNoValida($mensaje)';
}

/// Deja elegir la foto del comprobante con la cámara o de la galería. Las
/// pruebas lo reemplazan con un doble.
abstract interface class SelectorFoto {
  /// La foto elegida, o `null` si la persona no eligió ninguna. Lanza
  /// [FotoNoValida] si el archivo no sirve.
  Future<FotoComprobante?> elegir(OrigenFoto origen);
}

/// Arma la [FotoComprobante] de un archivo elegido, a partir de su [nombre]
/// (o su [tipoContenido], si lo trae) y sus [bytes]. Lanza [FotoNoValida] si
/// no es JPG, PNG ni WebP, si está vacía o si pesa más de [maxBytesFoto].
FotoComprobante fotoDesdeArchivo({
  required String nombre,
  required Uint8List bytes,
  String? tipoContenido,
}) {
  final punto = nombre.lastIndexOf('.');
  final sufijo = punto < 0 ? '' : nombre.substring(punto + 1).toLowerCase();
  final extension = switch (tipoContenido?.toLowerCase()) {
    'image/jpeg' || 'image/jpg' => 'jpg',
    'image/png' => 'png',
    'image/webp' => 'webp',
    _ => switch (sufijo) {
      'jpg' || 'jpeg' => 'jpg',
      'png' => 'png',
      'webp' => 'webp',
      _ => null,
    },
  };
  if (extension == null) {
    throw const FotoNoValida('Elige una foto en formato JPG o PNG.');
  }
  if (bytes.isEmpty) {
    throw const FotoNoValida('No pudimos leer la foto. Elige otra.');
  }
  if (bytes.length > maxBytesFoto) {
    throw const FotoNoValida(
      'La foto pesa demasiado. Elige otra o tómala de nuevo.',
    );
  }
  return FotoComprobante(bytes: bytes, extension: extension);
}
