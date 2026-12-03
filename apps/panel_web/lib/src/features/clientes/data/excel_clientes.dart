import 'dart:typed_data';

import 'package:excel/excel.dart';

import '../../../shared/zona_horaria.dart';
import '../domain/cliente_exportado.dart';

/// Nombre de la hoja del Excel de clientes.
const hojaClientes = 'Clientes';

/// Arma el `.xlsx` de [clientes] (en el orden recibido), con sus compras
/// de [anio]. Los montos van como número en soles, para poder sumarlos.
Uint8List armarExcelClientes(
  List<ClienteExportado> clientes, {
  required int anio,
}) {
  final libro = Excel.createExcel();
  final predeterminada = libro.getDefaultSheet();
  final hoja = libro[hojaClientes];

  final titulos = [
    'Negocio',
    'RUC o DNI',
    'Encargado',
    'Celular',
    'Dirección',
    'Referencia',
    'Estado en la app',
    'Forma de pago',
    'Límite de crédito (S/)',
    'Plazo (días)',
    'Último pedido',
    'Compras $anio (S/)',
    'Pedidos $anio',
    'Debe (S/)',
    'Vencido (S/)',
  ];
  hoja.appendRow([for (final titulo in titulos) TextCellValue(titulo)]);
  final negrita = CellStyle(bold: true);
  for (var columna = 0; columna < titulos.length; columna++) {
    hoja
            .cell(CellIndex.indexByColumnRow(columnIndex: columna, rowIndex: 0))
            .cellStyle =
        negrita;
  }

  for (final c in clientes) {
    final limite = c.limiteCreditoCentimos;
    final plazo = c.plazoCreditoDias;
    final ultimo = c.ultimoPedido;
    hoja.appendRow([
      TextCellValue(c.nombre),
      TextCellValue(c.documento ?? ''),
      TextCellValue(c.encargado ?? ''),
      TextCellValue(c.telefono ?? ''),
      TextCellValue(c.direccion ?? ''),
      TextCellValue(c.referencia ?? ''),
      TextCellValue(c.estado),
      TextCellValue(c.pago),
      limite == null ? null : _soles(limite),
      plazo == null ? null : IntCellValue(plazo),
      TextCellValue(ultimo == null ? '' : _dia(ultimo)),
      _soles(c.comprasAnioCentimos),
      IntCellValue(c.pedidosAnio),
      _soles(c.debeCentimos),
      _soles(c.vencidoCentimos),
    ]);
  }

  final monto = CellStyle(numberFormat: NumFormat.standard_2);
  for (var fila = 1; fila < hoja.maxRows; fila++) {
    for (final columna in const [8, 11, 13, 14]) {
      hoja
              .cell(
                CellIndex.indexByColumnRow(
                  columnIndex: columna,
                  rowIndex: fila,
                ),
              )
              .cellStyle =
          monto;
    }
  }
  const anchos = <double>[
    30, 14, 22, 14, 34, 26, 16, 14, 20, 12, 14, 18, 12, 12, 12, //
  ];
  for (final (columna, ancho) in anchos.indexed) {
    hoja.setColumnWidth(columna, ancho);
  }

  // `createExcel` trae una hoja vacía de más.
  if (predeterminada != null && predeterminada != hojaClientes) {
    libro.setDefaultSheet(hojaClientes);
    libro.delete(predeterminada);
  }
  final bytes = libro.encode();
  if (bytes == null) {
    throw StateError('No se pudo generar el archivo de Excel.');
  }
  return Uint8List.fromList(bytes);
}

CellValue _soles(int centimos) => DoubleCellValue(centimos / 100);

/// `2026-11-25`, en la hora del distribuidor: se ordena bien como texto.
String _dia(DateTime fecha) {
  final l = horaDistribuidor(fecha);
  String dos(int n) => '$n'.padLeft(2, '0');
  return '${l.year}-${dos(l.month)}-${dos(l.day)}';
}
