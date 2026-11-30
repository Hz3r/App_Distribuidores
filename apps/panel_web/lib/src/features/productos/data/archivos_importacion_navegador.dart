import 'package:file_picker/file_picker.dart';

import '../../reportes/data/exportador_archivos.dart';
import '../domain/archivos_importacion.dart';
import 'excel_productos.dart';

/// [ArchivosImportacion] con el navegador: elige el `.xlsx` y descarga la
/// plantilla.
class ArchivosImportacionNavegador implements ArchivosImportacion {
  const ArchivosImportacionNavegador([this._guardar = guardarConNavegador]);

  final GuardarArchivo _guardar;

  @override
  Future<List<List<String?>>?> elegirExcel() async {
    final archivo = await FilePicker.pickFile(
      dialogTitle: 'Elige el Excel con tus productos',
      type: FileType.custom,
      allowedExtensions: const ['xlsx'],
    );
    if (archivo == null) return null;
    return leerFilasExcel(await archivo.readAsBytes());
  }

  @override
  Future<void> descargarPlantilla() => _guardar(
    nombre: 'plantilla_productos.xlsx',
    bytes: armarPlantillaProductos(),
    tipoMime: tipoXlsx,
  );
}
