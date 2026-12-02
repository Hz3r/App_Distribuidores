import 'package:image_picker/image_picker.dart';

import '../domain/foto_comprobante.dart';

/// [SelectorFoto] con la cámara y la galería del teléfono. Achica la foto
/// antes de leerla: un comprobante se lee bien a 1600 px y así no pasa del
/// tamaño que acepta el bucket.
class SelectorFotoDispositivo implements SelectorFoto {
  SelectorFotoDispositivo([ImagePicker? selector])
    : _selector = selector ?? ImagePicker();

  final ImagePicker _selector;

  @override
  Future<FotoComprobante?> elegir(OrigenFoto origen) async {
    final archivo = await _selector.pickImage(
      source: switch (origen) {
        OrigenFoto.camara => ImageSource.camera,
        OrigenFoto.galeria => ImageSource.gallery,
      },
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 80,
    );
    if (archivo == null) return null;
    return fotoDesdeArchivo(
      nombre: archivo.name,
      tipoContenido: archivo.mimeType,
      bytes: await archivo.readAsBytes(),
    );
  }
}
