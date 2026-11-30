import 'dart:typed_data';

import 'package:excel/excel.dart';

import '../domain/importar_productos.dart';

/// Nombre de la hoja con los productos en la plantilla.
const hojaProductos = 'Productos';

/// Filas de la hoja "Productos" (o de la primera con datos) como texto por
/// celda. Los números enteros guardados como decimales (12.0) vuelven a
/// ser enteros, para que "Trae" se lea bien. Lanza si no es un `.xlsx`.
List<List<String?>> leerFilasExcel(Uint8List bytes) {
  final libro = Excel.decodeBytes(bytes);
  final hoja =
      libro.tables[hojaProductos] ??
      libro.tables.values.where((h) => h.maxRows > 0).firstOrNull;
  if (hoja == null) return const [];
  return [
    for (final fila in hoja.rows)
      [for (final celda in fila) _texto(celda?.value)],
  ];
}

String? _texto(CellValue? valor) => switch (valor) {
  null => null,
  TextCellValue(:final value) => value.toString(),
  IntCellValue(:final value) => '$value',
  DoubleCellValue(:final value) =>
    value == value.truncateToDouble() ? '${value.toInt()}' : '$value',
  BoolCellValue(:final value) => value ? 'sí' : 'no',
  final otro => otro.toString(),
};

/// La plantilla para llenar: hoja "Productos" vacía (solo encabezados,
/// con las columnas obligatorias resaltadas) y hoja "Instrucciones" con un
/// ejemplo. Así no hay filas de ejemplo que borrar.
Uint8List armarPlantillaProductos() {
  final libro = Excel.createExcel();
  final predeterminada = libro.getDefaultSheet();

  final hoja = libro[hojaProductos];
  hoja.appendRow([
    for (final c in columnasPlantilla) TextCellValue(c.encabezado),
  ]);
  for (final (i, c) in columnasPlantilla.indexed) {
    hoja
        .cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0))
        .cellStyle = CellStyle(
      bold: true,
      backgroundColorHex: c.obligatoria
          ? ExcelColor.fromHexString('#FEF3C7')
          : ExcelColor.fromHexString('#F1F5F9'),
    );
  }
  for (final (i, ancho) in const [34, 16, 16, 14, 26, 24, 14].indexed) {
    hoja.setColumnWidth(i, ancho.toDouble());
  }

  final ayuda = libro['Instrucciones'];
  final titulo = CellStyle(bold: true);
  void linea(String texto, {bool negrita = false}) {
    ayuda.appendRow([TextCellValue(texto)]);
    if (negrita) {
      ayuda
              .cell(
                CellIndex.indexByColumnRow(
                  columnIndex: 0,
                  rowIndex: ayuda.maxRows - 1,
                ),
              )
              .cellStyle =
          titulo;
    }
  }

  linea('Cómo llenar la hoja Productos', negrita: true);
  linea('');
  linea('Una fila por producto. Solo son obligatorios el nombre y el precio.');
  linea(
    'Se vende por: botella, unidad, kg… Es lo que compra el cliente al '
    'precio que pongas. Si lo dejas vacío, se usa "unidad".',
  );
  linea('Precio en S/: con punto o coma para los decimales, por ejemplo 4.50.');
  linea(
    'Stock inicial: cuántas tienes hoy (botellas, kg…). Puede quedar vacío.',
  );
  linea('Categoría: si no existe, se crea al importar.');
  linea('');
  linea(
    'Las cajas, los six packs y los precios por cantidad se agregan después '
    'en el panel, desde cada producto.',
  );
  linea(
    'Si el producto ya existe (mismo SKU o, si no tiene, mismo nombre), solo '
    'se actualiza su precio. Su stock no cambia.',
  );
  linea('');
  linea('Ejemplo', negrita: true);
  ayuda.appendRow([
    for (final c in columnasPlantilla) TextCellValue(c.encabezado),
  ]);
  ayuda.appendRow([
    TextCellValue('Cerveza Lager 650 ml'),
    TextCellValue('Cerveza'),
    TextCellValue('Cusqueña'),
    TextCellValue('CUS-650'),
    TextCellValue('botella'),
    DoubleCellValue(4.5),
    IntCellValue(240),
  ]);
  ayuda.appendRow([
    TextCellValue('Pisco Quebranta'),
    TextCellValue('Pisco'),
    null,
    null,
    TextCellValue('botella'),
    DoubleCellValue(35.9),
    null,
  ]);
  ayuda.setColumnWidth(0, 34);
  for (var i = 1; i < columnasPlantilla.length; i++) {
    ayuda.setColumnWidth(i, 18);
  }

  if (predeterminada != null &&
      predeterminada != hojaProductos &&
      predeterminada != 'Instrucciones') {
    libro.setDefaultSheet(hojaProductos);
    libro.delete(predeterminada);
  }
  final bytes = libro.encode();
  if (bytes == null) throw StateError('No se pudo armar la plantilla.');
  return Uint8List.fromList(bytes);
}
