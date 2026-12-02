import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'elegir_imagen.g.dart';

/// De dónde sale la imagen que la persona adjunta.
enum OrigenImagen { camara, galeria }

/// Una imagen lista para subir: sus [bytes], su [extension] sin punto
/// (`jpg`, `png` o `webp`) y su [tipoMime].
typedef ImagenElegida = ({Uint8List bytes, String extension, String tipoMime});

/// Abre la cámara o la galería y devuelve la imagen; `null` si la persona
/// canceló.
typedef ElegirImagen = Future<ImagenElegida?> Function(OrigenImagen origen);

/// Lado máximo, en píxeles, de la imagen que se sube: basta para leer un
/// comprobante y no pasa de los límites de Storage.
const _ladoMaximo = 1600.0;

/// Cómo se elige una imagen; las pruebas lo reemplazan para no abrir nada.
@Riverpod(keepAlive: true)
ElegirImagen elegirImagen(Ref ref) => elegirImagenDelDispositivo;

/// [ElegirImagen] con `image_picker`. Reduce la imagen antes de devolverla.
Future<ImagenElegida?> elegirImagenDelDispositivo(OrigenImagen origen) async {
  final archivo = await ImagePicker().pickImage(
    source: switch (origen) {
      OrigenImagen.camara => ImageSource.camera,
      OrigenImagen.galeria => ImageSource.gallery,
    },
    maxWidth: _ladoMaximo,
    maxHeight: _ladoMaximo,
    imageQuality: 85,
  );
  if (archivo == null) return null;
  final (:extension, :tipoMime) = formatoDeImagen(archivo.name);
  return (
    bytes: await archivo.readAsBytes(),
    extension: extension,
    tipoMime: tipoMime,
  );
}

/// Extensión y tipo MIME que Storage acepta para el archivo [nombre]: `png`
/// y `webp` se conservan; cualquier otro se trata como `jpg` (es lo que
/// entrega `image_picker` al reducir una foto).
({String extension, String tipoMime}) formatoDeImagen(String nombre) {
  final minusculas = nombre.toLowerCase();
  if (minusculas.endsWith('.png')) {
    return (extension: 'png', tipoMime: 'image/png');
  }
  if (minusculas.endsWith('.webp')) {
    return (extension: 'webp', tipoMime: 'image/webp');
  }
  return (extension: 'jpg', tipoMime: 'image/jpeg');
}
