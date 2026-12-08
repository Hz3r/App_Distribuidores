import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:panel_web/src/features/clientes/data/excel_clientes.dart';
import 'package:panel_web/src/features/clientes/domain/cliente_exportado.dart';
import 'package:panel_web/src/features/reportes/data/exportador_archivos.dart';

import '../soporte/hora_lima.dart';

void main() {
  final clientes = [
    ClienteExportado(
      nombre: 'Bodega El Roble',
      documento: '20601234567',
      encargado: 'Rosa Quispe',
      telefono: '987654321',
      direccion: 'Av. Los Olivos 123',
      estado: 'Ya entra',
      pago: 'Crédito',
      limiteCreditoCentimos: 500000,
      plazoCreditoDias: 15,
      // 24 nov a las 23:30 en Lima: en UTC ya es 25.
      ultimoPedido: enLima(2026, 11, 24, 23, 30),
      comprasAnioCentimos: 34050,
      pedidosAnio: 2,
      debeCentimos: 30000,
      vencidoCentimos: 12000,
    ),
    const ClienteExportado(
      nombre: 'Minimarket Sol',
      estado: 'Sin invitar',
      pago: 'Contado',
    ),
  ];

  test('una fila por cliente, con montos en soles y la fecha del '
      'distribuidor', () {
    final libro = Excel.decodeBytes(armarExcelClientes(clientes, anio: 2026));

    expect(libro.tables.keys, [hojaClientes]);
    final filas = libro.tables[hojaClientes]!.rows;
    Object? valor(int fila, int columna) =>
        switch (filas[fila][columna]?.value) {
          TextCellValue(:final value) => value.toString(),
          IntCellValue(:final value) => value,
          DoubleCellValue(:final value) => value,
          _ => null,
        };

    expect(filas, hasLength(3));
    expect(valor(0, 0), 'Negocio');
    expect(valor(0, 11), 'Compras 2026 (S/)');
    expect(valor(1, 0), 'Bodega El Roble');
    expect(valor(1, 2), 'Rosa Quispe');
    expect(valor(1, 6), 'Ya entra');
    expect(valor(1, 7), 'Crédito');
    expect(valor(1, 8), 5000);
    expect(valor(1, 9), 15);
    expect(valor(1, 10), '2026-11-24');
    expect(valor(1, 11), 340.5);
    expect(valor(1, 12), 2);
    expect(valor(1, 13), 300);
    expect(valor(1, 14), 120);
    // Sin crédito ni compras: celdas vacías o en cero.
    expect(valor(2, 8), isNull);
    expect(valor(2, 10), '');
    expect(valor(2, 11), 0);
  });

  test('el exportador lo guarda con la fecha en el nombre', () async {
    String? guardado;
    String? tipo;
    // El guardado real se reemplaza para capturar el archivo.
    final exportador = ExportadorArchivos(({
      required String nombre,
      required Uint8List bytes,
      required String tipoMime,
    }) async {
      guardado = nombre;
      tipo = tipoMime;
      return true;
    });

    await exportador.exportarClientes(
      clientes: clientes,
      anio: 2026,
      dia: DateTime.utc(2026, 11, 5),
    );

    expect(guardado, 'clientes_2026-11-05.xlsx');
    expect(tipo, tipoXlsx);
  });
}
