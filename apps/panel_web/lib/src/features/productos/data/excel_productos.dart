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

/// La plantilla para llenar: hoja "Productos" con los encabezados y dos
/// filas de ejemplo, y hoja "Instrucciones".
Uint8List armarPlantillaProductos() {
  final libro = Excel.createExcel();
  final predeterminada = libro.getDefaultSheet();

  final hoja = libro[hojaProductos];
  hoja.appendRow([for (final c in columnasPlantilla) TextCellValue(c)]);
  final negrita = CellStyle(bold: true);
  for (var i = 0; i < columnasPlantilla.length; i++) {
    hoja
            .cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0))
            .cellStyle =
        negrita;
  }
  for (final ejemplo in const [
    [
      'Cerveza Lager 650 ml',
      'Cerveza',
      'Cusqueña',
      'CUS-650',
      'botella',
      'Botella',
      1,
      4.5,
      240,
    ],
    [
      'Cerveza Lager 650 ml',
      'Cerveza',
      'Cusqueña',
      'CUS-650',
      'botella',
      'Caja x12',
      12,
      50.0,
      null,
    ],
  ]) {
    hoja.appendRow([
      for (final v in ejemplo)
        switch (v) {
          final int n => IntCellValue(n),
          final double d => DoubleCellValue(d),
          final String t => TextCellValue(t),
          _ => null,
        },
    ]);
  }
  for (final (i, ancho) in const [30, 16, 16, 14, 14, 16, 8, 12, 18].indexed) {
    hoja.setColumnWidth(i, ancho.toDouble());
  }

  final ayuda = libro['Instrucciones'];
  for (final linea in const [
    'Cómo llenar la hoja Productos',
    '',
    'Una fila por presentación. Las filas con el mismo SKU (o, si no tienen '
        'SKU, el mismo nombre) son un mismo producto.',
    'Obligatorias: Producto, Presentación, Trae y Precio (S/).',
    'Trae: cuántas unidades base incluye la presentación (una caja x12 trae '
        '12).',
    'Precio (S/): con punto o coma para los decimales, por ejemplo 4.50.',
    'Se cuenta en: botella, unidad, kg… Si lo dejas vacío, se usa "unidad".',
    'Disponible inicial: cuánto puedes ofrecer, en unidades base. Solo se '
        'usa para productos nuevos.',
    'Categoría: si no existe, se crea al importar.',
    'Si el producto ya existe (mismo SKU o nombre), se actualizan los '
        'precios de sus presentaciones y se agregan las nuevas. Su '
        'disponibilidad no cambia.',
    'Borra las filas de ejemplo antes de importar.',
  ]) {
    ayuda.appendRow([TextCellValue(linea)]);
  }
  ayuda.setColumnWidth(0, 110);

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
