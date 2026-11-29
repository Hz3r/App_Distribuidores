import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:panel_web/src/features/clientes/domain/cuenta_cliente.dart';

import '../soporte/dobles_clientes.dart';
import '../soporte/dobles_pedidos.dart';
import '../soporte/hora_lima.dart';

void main() {
  // 10 a. m. en Lima. `ayer` y `manana` son fechas de calendario
  // (`vence_en`), que no se convierten de zona.
  final ahora = enLima(2026, 11, 25, 10);
  final ayer = DateTime(2026, 11, 24);
  final manana = DateTime(2026, 11, 26);

  Pedido aCredito(
    String id, {
    String clienteId = 'c1',
    int total = 10000,
    int? saldo,
    DateTime? vence,
    EstadoPedido estado = EstadoPedido.entregado,
    DateTime? creado,
  }) => pedido(
    id,
    clienteId: clienteId,
    estado: estado,
    condicion: CondicionPago.credito,
    total: total,
    saldo: saldo,
    venceEn: vence,
    creadoEn: creado ?? enLima(2026, 11, 20, 9),
  );

  group('deudaDe', () {
    test('suma lo que falta cobrar, al contado y a crédito', () {
      final deuda = deudaDe([
        pedido('a', total: 5000),
        aCredito('b', total: 8000, saldo: 3000, vence: manana),
      ], ahora);

      expect(deuda.porCobrarCentimos, 8000);
      expect(deuda.deudaCreditoCentimos, 3000);
      expect(deuda.vencidoCentimos, 0);
      expect(deuda.tieneDeuda, isTrue);
      expect(deuda.tieneVencido, isFalse);
    });

    test('lo vencido es el crédito con saldo cuya fecha ya pasó', () {
      final deuda = deudaDe([
        aCredito('a', saldo: 4000, vence: ayer),
        aCredito('b', saldo: 2500, vence: manana),
        aCredito('c', saldo: 0, vence: ayer),
      ], ahora);

      expect(deuda.vencidoCentimos, 4000);
      expect(deuda.deudaCreditoCentimos, 6500);
    });

    test('los cancelados no deben nada', () {
      final deuda = deudaDe([
        pedido('a', estado: EstadoPedido.cancelado, total: 9000),
        aCredito('b', estado: EstadoPedido.cancelado, saldo: 3000, vence: ayer),
      ], ahora);

      expect(deuda.tieneDeuda, isFalse);
      expect(deuda.vencidoCentimos, 0);
    });
  });

  test('deudasPorCliente agrupa por cliente y deja fuera a quien no debe', () {
    final deudas = deudasPorCliente([
      pedido('a', clienteId: 'c1', total: 1000),
      pedido('b', clienteId: 'c1', total: 2000),
      aCredito('c', clienteId: 'c2', saldo: 500, vence: ayer),
      pedido('d', clienteId: 'c3', total: 700, saldo: 0),
    ], ahora);

    expect(deudas.keys, unorderedEquals(['c1', 'c2']));
    expect(deudas['c1']!.porCobrarCentimos, 3000);
    expect(deudas['c2']!.vencidoCentimos, 500);
  });

  group('cuentaDe', () {
    test('compras del mes y en total, sin cancelados', () {
      final cuenta = cuentaDe(cliente('c1'), [
        pedido('a', total: 5000, creadoEn: enLima(2026, 11, 3, 9)),
        pedido('b', total: 2000, saldo: 0, creadoEn: enLima(2026, 11, 1)),
        pedido('c', total: 4000, saldo: 0, creadoEn: enLima(2026, 10, 31, 23)),
        pedido(
          'd',
          estado: EstadoPedido.cancelado,
          total: 9900,
          creadoEn: enLima(2026, 11, 10),
        ),
      ], ahora);

      expect(cuenta.comprasMesCentimos, 7000);
      expect(cuenta.pedidosMes, 2);
      expect(cuenta.comprasTotalCentimos, 11000);
      expect(cuenta.pedidosTotal, 3);
      expect(cuenta.primerPedido, enLima(2026, 10, 31, 23));
      expect(cuenta.ultimoPedido, enLima(2026, 11, 3, 9));
      expect(cuenta.deuda.porCobrarCentimos, 5000);
      expect(cuenta.credito, isNull);
    });

    test('sin pedidos todo queda en cero', () {
      final cuenta = cuentaDe(cliente('c1'), const [], ahora);

      expect(cuenta.comprasTotalCentimos, 0);
      expect(cuenta.primerPedido, isNull);
      expect(cuenta.deuda.tieneDeuda, isFalse);
    });

    test('con crédito: usado es la deuda a crédito; lo disponible no baja de '
        'cero', () {
      final conCredito = cliente('c1', limiteCentimos: 10000, plazoDias: 15);

      final normal = cuentaDe(conCredito, [
        aCredito('a', saldo: 3000, vence: manana),
        pedido('b', total: 5000), // al contado: no usa crédito
      ], ahora).credito!;
      expect(normal.usadoCentimos, 3000);
      expect(normal.disponibleCentimos, 7000);
      expect(normal.proporcionUsada, closeTo(0.3, 0.001));
      expect(normal.plazoDias, 15);

      // Si bajaron el límite por debajo de lo que ya debe.
      final pasado = cuentaDe(conCredito, [
        aCredito('a', total: 15000, saldo: 12000, vence: manana),
      ], ahora).credito!;
      expect(pasado.disponibleCentimos, 0);
      expect(pasado.proporcionUsada, 1);
    });
  });
}
