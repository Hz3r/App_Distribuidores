/// Archivos de la importación de productos. Las pruebas lo reemplazan.
abstract interface class ArchivosImportacion {
  /// Pide un `.xlsx` y devuelve las filas de su hoja de productos (texto
  /// por celda), o null si la persona canceló. Lanza si no se puede leer.
  Future<List<List<String?>>?> elegirExcel();

  /// Descarga la plantilla para llenar.
  Future<void> descargarPlantilla();
}
