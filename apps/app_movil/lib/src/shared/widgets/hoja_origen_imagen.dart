import 'package:material_ui/material_ui.dart';

import '../elegir_imagen.dart';

/// Lo que la persona elige en [mostrarHojaOrigenImagen].
sealed class EleccionImagen {
  const EleccionImagen();
}

/// Tomar una foto o elegir una de la galería.
class ElegirDesde extends EleccionImagen {
  const ElegirDesde(this.origen);

  final OrigenImagen origen;
}

/// Quitar la imagen que ya había.
class QuitarImagen extends EleccionImagen {
  const QuitarImagen();
}

/// Hoja con "Tomar foto" y "Elegir de la galería" y, con [textoQuitar], una
/// opción para quitar la imagen actual. Devuelve la elección; `null` si se
/// cerró sin elegir.
Future<EleccionImagen?> mostrarHojaOrigenImagen(
  BuildContext context, {
  String? textoQuitar,
}) {
  return showModalBottomSheet<EleccionImagen>(
    context: context,
    builder: (contexto) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Tomar foto'),
              onTap: () => Navigator.pop(
                contexto,
                const ElegirDesde(OrigenImagen.camara),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Elegir de la galería'),
              onTap: () => Navigator.pop(
                contexto,
                const ElegirDesde(OrigenImagen.galeria),
              ),
            ),
            if (textoQuitar != null)
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: Text(textoQuitar),
                onTap: () => Navigator.pop(contexto, const QuitarImagen()),
              ),
          ],
        ),
      ),
    ),
  );
}
