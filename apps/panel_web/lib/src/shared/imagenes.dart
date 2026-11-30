import 'dart:typed_data';

/// Peso máximo de una imagen que sube el panel (logo, foto de producto).
/// El bucket `catalogo` acepta hasta 5 MB, pero la app de la bodega
/// descarga cada imagen en el celular: se pide algo más liviano.
const pesoMaximoImagen = 2 * 1024 * 1024;

/// Peso máximo del archivo que se elige. Se acepta más que
/// [pesoMaximoImagen] porque antes de subirlo se ajusta a un cuadrado de
/// 800 px, que pesa mucho menos (una foto de celular suele pasar de 2 MB).
const pesoMaximoOriginal = 15 * 1024 * 1024;

/// Null si [bytes] sirve para ajustarse y subirse; si no, el motivo.
String? validarOriginal(Uint8List bytes, {String que = 'La imagen'}) {
  if (tipoDeImagen(bytes) == null) {
    return '$que debe ser una imagen PNG, JPG o WebP.';
  }
  if (bytes.length > pesoMaximoOriginal) {
    return '$que pesa más de 15 MB. Usa una imagen más liviana.';
  }
  return null;
}

/// Tipos de imagen que acepta el bucket `catalogo`.
enum TipoImagen {
  png('image/png', 'png'),
  jpeg('image/jpeg', 'jpg'),
  webp('image/webp', 'webp');

  const TipoImagen(this.mime, this.extension);

  final String mime;
  final String extension;
}

/// Tipo de imagen según sus primeros bytes (no por el nombre del archivo,
/// que puede mentir), o null si no es PNG, JPEG ni WebP.
TipoImagen? tipoDeImagen(Uint8List bytes) {
  bool empieza(List<int> firma, [int desde = 0]) {
    if (bytes.length < desde + firma.length) return false;
    for (var i = 0; i < firma.length; i++) {
      if (bytes[desde + i] != firma[i]) return false;
    }
    return true;
  }

  if (empieza(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])) {
    return TipoImagen.png;
  }
  if (empieza(const [0xFF, 0xD8, 0xFF])) return TipoImagen.jpeg;
  // RIFF....WEBP
  if (empieza(const [0x52, 0x49, 0x46, 0x46]) &&
      empieza(const [0x57, 0x45, 0x42, 0x50], 8)) {
    return TipoImagen.webp;
  }
  return null;
}

/// Null si [bytes] sirve; si no, el motivo para mostrar. [que] nombra la
/// imagen en el mensaje: `El logo`, `La foto`.
String? validarImagen(Uint8List bytes, {String que = 'La imagen'}) {
  if (tipoDeImagen(bytes) == null) {
    return '$que debe ser una imagen PNG, JPG o WebP.';
  }
  if (bytes.length > pesoMaximoImagen) {
    return '$que pesa más de 2 MB. Usa una imagen más liviana.';
  }
  return null;
}

/// Ruta dentro del bucket `catalogo` de la imagen publicada en [url], si
/// está dentro de [carpeta] (por ejemplo `<distribuidor_id>/productos/`);
/// si no (otra carpeta, otro sitio), null: esos archivos no se tocan.
String? rutaEnCatalogo(String url, String carpeta) {
  const marcador = '/storage/v1/object/public/catalogo/';
  final indice = url.indexOf(marcador);
  if (indice < 0) return null;
  final ruta = Uri.decodeComponent(
    url.substring(indice + marcador.length).split('?').first,
  );
  return ruta.startsWith(carpeta) && !ruta.contains('..') ? ruta : null;
}

/// Qué hacer con una imagen al guardar.
sealed class CambioImagen {
  const CambioImagen();
}

/// Dejar la que está.
final class MantenerImagen extends CambioImagen {
  const MantenerImagen();
}

/// Quitarla.
final class QuitarImagen extends CambioImagen {
  const QuitarImagen();
}

/// Reemplazarla por [bytes] (todavía sin subir).
final class NuevaImagen extends CambioImagen {
  const NuevaImagen(this.bytes);

  final Uint8List bytes;
}
