import 'dart:typed_data';

import 'package:core/core.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import '../../clientes/data/excel_clientes.dart';
import '../../clientes/domain/cliente_exportado.dart';
import '../domain/exportador.dart';
import '../domain/periodo.dart';
import 'excel_pedidos.dart';
import 'guia_pdf.dart';

/// Entrega un archivo a la persona. Devuelve `false` si canceló.
typedef GuardarArchivo = Future<bool> Function({
  required String nombre,
  required Uint8List bytes,
  required String tipoMime,
});

/// Guarda con `file_picker`: en la web dispara la descarga del navegador (que
/// no dice dónde quedó); en el celular la persona elige dónde, o cancela.
Future<bool> guardarArchivo({
  required String nombre,
  required Uint8List bytes,
  required String tipoMime,
}) async {
  final guardado = await FilePicker.saveFile(
    fileName: nombre,
    bytes: bytes,
    mimeType: tipoMime,
  );
  return kIsWeb || guardado != null;
}

const tipoXlsx =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
const tipoPdf = 'application/pdf';

/// [Exportador] que arma los archivos en el propio dispositivo y los guarda.
class ExportadorArchivos implements Exportador {
  /// [_guardar] se reemplaza en las pruebas para capturar el archivo.
  ExportadorArchivos([this._guardar = guardarArchivo]);

  final GuardarArchivo _guardar;

  @override
  Future<bool> exportarPedidos({
    required List<Pedido> pedidos,
    required Map<String, String> nombreCliente,
    required Periodo periodo,
  }) {
    return _guardar(
      nombre: 'pedidos_${periodo.paraArchivo}.xlsx',
      bytes: armarExcelPedidos(pedidos, nombreCliente: nombreCliente),
      tipoMime: tipoXlsx,
    );
  }

  @override
  Future<bool> exportarClientes({
    required List<ClienteExportado> clientes,
    required int anio,
    required DateTime dia,
  }) {
    String dos(int n) => '$n'.padLeft(2, '0');
    return _guardar(
      nombre: 'clientes_${dia.year}-${dos(dia.month)}-${dos(dia.day)}.xlsx',
      bytes: armarExcelClientes(clientes, anio: anio),
      tipoMime: tipoXlsx,
    );
  }

  @override
  Future<bool> descargarGuia({
    required Pedido pedido,
    required Distribuidor distribuidor,
    ClienteNegocio? cliente,
  }) async {
    return _guardar(
      nombre: 'guia_pedido_${pedido.numero}.pdf',
      bytes: await armarGuiaPdf(
        pedido: pedido,
        distribuidor: distribuidor,
        cliente: cliente,
      ),
      tipoMime: tipoPdf,
    );
  }
}
