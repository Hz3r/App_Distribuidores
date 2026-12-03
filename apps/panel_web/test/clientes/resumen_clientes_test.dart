import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:panel_web/src/features/clientes/domain/resumen_clientes.dart';
import 'package:panel_web/src/shared/widgets/avatar_iniciales.dart';

import '../soporte/dobles_clientes.dart';
import '../soporte/dobles_pedidos.dart';
import '../soporte/hora_lima.dart';

/// Hoy: 25 nov 2026, 10:00 en Lima.
final ahora = ahoraDePrueba;

void main() {
  group('resumirClientes', () {
    final clientes = [
      cliente('c1'),
      cliente('c2'),
      cliente('c3'),
      cliente('c4', activo: false),
    ];
    final pedidos = [
      pedido('a', clienteId: 'c1', total: 12000),
      pedido('b', clienteId: 'c1', total: 8000, creadoEn: enLima(2026, 11, 3)),
      pedido(
        'x',
        clienteId: 'c1',
        total: 99900,
        estado: EstadoPedido.cancelado,
      ),
      pedido('c', clienteId: 'c2', total: 5000, creadoEn: enLima(2026, 10, 16)),
      pedido('d', clienteId: 'c4', total: 3000, creadoEn: enLima(2026, 11, 20)),
    ];

    test('último pedido y compras del año de cada cliente; los cancelados '
        'no cuentan', () {
      final resumen = resumirClientes(clientes, pedidos, ahora);

      expect(resumen.anio, 2026);
      final roble = resumen.de('c1');
      expect(roble.comprasAnioCentimos, 20000);
      expect(roble.pedidosAnio, 2);
      expect(diasDesde(roble.ultimoPedido!, ahora), 0);
      expect(resumen.de('c2').comprasAnioCentimos, 5000);
      // Sin pedidos: nada.
      expect(resumen.de('c3').ultimoPedido, isNull);
      expect(resumen.de('c3').comprasAnioCentimos, 0);
    });

    test('cuenta quién compró en 30 días y quién no (solo activos)', () {
      final resumen = resumirClientes(clientes, pedidos, ahora);

      // c1 y c4 compraron hace poco.
      expect(resumen.compraron30, 2);
      // c2 (hace 40 días) y c3 (nunca); c4 está inactivo.
      expect(resumen.sinComprar30, 2);
    });

    test('ticket promedio del mes y del mes anterior', () {
      final resumen = resumirClientes(clientes, pedidos, ahora);

      // Noviembre: 120 + 80 + 30 en 3 pedidos.
      expect(resumen.ticketMesCentimos, 7667);
      expect(resumen.ticketMesAnteriorCentimos, 5000);
      expect(
        variacionPorcentual(
          resumen.ticketMesCentimos,
          resumen.ticketMesAnteriorCentimos,
        ),
        53,
      );
    });

    test('sin pedidos no hay ticket ni con qué comparar', () {
      final resumen = resumirClientes(clientes, const [], ahora);

      expect(resumen.ticketMesCentimos, isNull);
      expect(resumen.compraron30, 0);
      expect(resumen.sinComprar30, 3);
      expect(variacionPorcentual(1000, null), isNull);
      expect(variacionPorcentual(1000, 0), isNull);
    });

    test('lee desde el año en curso o, en enero, desde diciembre', () {
      expect(inicioDelResumenClientes(ahora), enLima(2026));
      expect(
        inicioDelResumenClientes(enLima(2027, 1, 10, 9)),
        enLima(2026, 12),
      );
    });
  });

  group('haceCuanto', () {
    test('cuenta días de calendario del distribuidor', () {
      expect(haceCuanto(enLima(2026, 11, 25, 0, 5), ahora), 'Hoy');
      // Ayer a las 23:59 es "Ayer", aunque hayan pasado solo diez horas.
      expect(haceCuanto(enLima(2026, 11, 24, 23, 59), ahora), 'Ayer');
      expect(haceCuanto(enLima(2026, 11, 22, 9), ahora), 'Hace 3 días');
    });
  });

  group('historialDe', () {
    final pedidos = [
      pedido('a', numero: 30, total: 18000),
      pedido('b', numero: 20, total: 16000, creadoEn: enLima(2026, 11, 2, 9)),
      pedido(
        'c',
        numero: 25,
        total: 9900,
        estado: EstadoPedido.cancelado,
        creadoEn: enLima(2026, 11, 10),
      ),
      // 2025: uno antes de esta fecha y otro después.
      pedido('d', numero: 5, total: 7000, creadoEn: enLima(2025, 6, 1)),
      pedido('e', numero: 6, total: 50000, creadoEn: enLima(2025, 12, 20)),
    ];

    test('compara el año con el anterior hasta la misma fecha', () {
      final h = historialDe(pedidos, ahora);

      expect(h.anio, 2026);
      expect(h.comprasAnioCentimos, 34000);
      expect(h.pedidosAnio, 2);
      // Solo cuenta lo de 2025 hasta el 25 de noviembre.
      expect(h.comprasAnioAnteriorCentimos, 7000);
      expect(h.pedidosAnioAnterior, 1);
      expect(h.ticketCentimos, 17000);
      expect(h.ticketAnteriorCentimos, 7000);
      expect(h.ultimo?.numero, 30);
      // Del 2 al 25 de noviembre, dos pedidos.
      expect(h.diasEntrePedidos, 23);
    });

    test('sin compras', () {
      final h = historialDe(const [], ahora);

      expect(h.comprasAnioCentimos, 0);
      expect(h.ticketCentimos, isNull);
      expect(h.ultimo, isNull);
      expect(h.diasEntrePedidos, isNull);
    });

    test('compras por mes y años con compras', () {
      final meses = comprasPorMes(pedidos, 2026);
      expect(meses, hasLength(12));
      expect(meses[10], 34000);
      expect(meses.where((m) => m > 0), hasLength(1));
      expect(comprasPorMes(pedidos, 2025)[5], 7000);
      expect(comprasPorMes(pedidos, 2025)[11], 50000);
      expect(aniosConCompras(pedidos, ahora), [2026, 2025]);
      expect(aniosConCompras(const [], ahora), [2026]);
    });

    test('un pedido de fin de año cuenta en el año del distribuidor', () {
      // 31 dic 2026 a las 23:00 en Lima ya es 1 ene 2027 en UTC.
      final fin = [
        pedido('z', total: 1000, creadoEn: enLima(2026, 12, 31, 23)),
      ];

      expect(comprasPorMes(fin, 2026)[11], 1000);
      expect(comprasPorMes(fin, 2027)[0], 0);
    });
  });

  group('loQueMasCompra', () {
    PedidoItem linea(
      String producto,
      String nombre, {
      required int cantidad,
      required int factor,
      required int subtotal,
    }) => PedidoItem(
      id: 'i-$producto-$subtotal',
      distribuidorId: 'd1',
      pedidoId: 'x',
      presentacionId: 'pr-$producto',
      productoId: producto,
      nombreProducto: nombre,
      nombrePresentacion: 'Caja',
      factor: factor,
      cantidad: cantidad,
      precioUnitarioCentimos: subtotal ~/ cantidad,
      subtotalCentimos: subtotal,
      creadoEn: ahoraDePrueba,
    );

    test('suma por producto en unidades base, de mayor a menor', () {
      final pedidos = [
        pedido(
          'a',
          items: [
            linea('p1', 'Cerveza', cantidad: 2, factor: 12, subtotal: 9000),
            linea('p2', 'Pisco', cantidad: 1, factor: 1, subtotal: 4000),
          ],
        ),
        pedido(
          'b',
          creadoEn: enLima(2026, 3, 1),
          items: [
            linea('p1', 'Cerveza', cantidad: 3, factor: 1, subtotal: 1500),
            linea('p3', 'Ron', cantidad: 1, factor: 6, subtotal: 20000),
          ],
        ),
        pedido(
          'c',
          estado: EstadoPedido.cancelado,
          items: [
            linea('p2', 'Pisco', cantidad: 9, factor: 1, subtotal: 90000),
          ],
        ),
        pedido(
          'd',
          creadoEn: enLima(2025, 3, 1),
          items: [
            linea('p2', 'Pisco', cantidad: 9, factor: 1, subtotal: 90000),
          ],
        ),
      ];

      final top = loQueMasCompra(pedidos, 2026, cuantos: 2);

      expect(top.map((p) => '${p.nombre} ${p.centimos} ${p.unidades}'), [
        'Ron 20000 6',
        'Cerveza 10500 27',
      ]);
      expect(loQueMasCompra(pedidos, 2025).single.nombre, 'Pisco');
    });
  });

  group('inicialesDe', () {
    test('dos iniciales en mayúsculas, sin signos', () {
      expect(inicialesDe('Bodega Don Pepe'), 'BD');
      expect(inicialesDe('  licorería   la esquina '), 'LL');
      expect(inicialesDe('Ñandú'), 'Ñ');
      expect(inicialesDe('"El Sol" & Cía'), 'SC');
      expect(inicialesDe('24 Horas'), '2H');
      expect(inicialesDe('  '), '?');
    });
  });
}
