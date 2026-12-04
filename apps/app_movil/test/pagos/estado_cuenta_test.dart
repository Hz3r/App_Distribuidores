import 'package:app_movil/src/features/pagos/domain/estado_cuenta.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fabricas_pagos.dart';

void main() {
  // 5 de diciembre de 2026, 10:00 en Lima.
  final ahora = DateTime.utc(2026, 12, 5, 15);

  /// La mezcla de pedidos de los totales:
  /// - a: entregado contado, saldo 5000
  /// - b: entregado crédito vencido (4 dic), saldo 12000
  /// - c: entregado crédito por vencer (9 dic), saldo 3000
  /// - d: recibido contado, saldo 6290
  /// - e: confirmado crédito, saldo 7000
  /// - f: cancelado con saldo (se ignora)
  /// - g: entregado con saldo 0 (se ignora)
  List<Pedido> mezcla() => [
    pedidoConSaldo('a', numero: 1, total: 5000),
    pedidoConSaldo(
      'b',
      numero: 2,
      condicion: CondicionPago.credito,
      total: 20000,
      saldo: 12000,
      venceEn: DateTime(2026, 12, 4),
    ),
    pedidoConSaldo(
      'c',
      numero: 3,
      condicion: CondicionPago.credito,
      total: 3000,
      venceEn: DateTime(2026, 12, 9),
    ),
    pedidoConSaldo('d', numero: 4, estado: EstadoPedido.recibido, total: 6290),
    pedidoConSaldo(
      'e',
      numero: 5,
      estado: EstadoPedido.confirmado,
      condicion: CondicionPago.credito,
      total: 7000,
      plazo: 15,
    ),
    pedidoConSaldo('f', numero: 6, estado: EstadoPedido.cancelado, total: 9999),
    pedidoConSaldo('g', numero: 7, total: 4000, saldo: 0),
  ];

  group('calcularEstadoCuenta', () {
    test('la deuda suma el saldo de los entregados, a contado o a crédito', () {
      final estado = calcularEstadoCuenta(
        pedidosConSaldo: mezcla(),
        bodega: bodegaConCredito(),
        ahora: ahora,
      );
      expect(estado.deudaCentimos, 5000 + 12000 + 3000);
    });

    test('lo vencido son los entregados a crédito con vence_en pasado', () {
      final estado = calcularEstadoCuenta(
        pedidosConSaldo: mezcla(),
        bodega: bodegaConCredito(),
        ahora: ahora,
      );
      expect(estado.vencidoCentimos, 12000);
    });

    test('por pagar al recibir suma los no entregados a contado', () {
      final estado = calcularEstadoCuenta(
        pedidosConSaldo: mezcla(),
        bodega: bodegaConCredito(),
        ahora: ahora,
      );
      expect(estado.porPagarAlRecibirCentimos, 6290);
    });

    test('el crédito usado suma los pedidos a crédito, entregados o no', () {
      final estado = calcularEstadoCuenta(
        pedidosConSaldo: mezcla(),
        bodega: bodegaConCredito(),
        ahora: ahora,
      );
      expect(estado.creditoUsadoCentimos, 12000 + 3000 + 7000);
    });

    test('límite y disponible salen de la bodega con crédito habilitado', () {
      final estado = calcularEstadoCuenta(
        pedidosConSaldo: mezcla(),
        bodega: bodegaConCredito(limite: 100000),
        ahora: ahora.subtract(const Duration(days: 3)),
      );
      expect(estado.limiteCreditoCentimos, 100000);
      expect(estado.creditoDisponibleCentimos, 100000 - 22000);
    });

    test('con deuda vencida el crédito queda bloqueado y sin disponible', () {
      // La base rechaza todo pedido a crédito con un pedido a crédito vencido.
      final estado = calcularEstadoCuenta(
        pedidosConSaldo: mezcla(),
        bodega: bodegaConCredito(limite: 100000),
        ahora: ahora,
      );
      expect(estado.vencidoCentimos, 12000);
      expect(estado.creditoBloqueado, isTrue);
      expect(estado.creditoDisponibleCentimos, 0);
      // El límite y lo usado se siguen mostrando.
      expect(estado.limiteCreditoCentimos, 100000);
      expect(estado.creditoUsadoCentimos, 22000);
    });

    test('sin deuda vencida el crédito no está bloqueado', () {
      final estado = calcularEstadoCuenta(
        pedidosConSaldo: [
          pedidoConSaldo(
            'c',
            condicion: CondicionPago.credito,
            total: 3000,
            venceEn: DateTime(2026, 12, 9),
          ),
        ],
        bodega: bodegaConCredito(limite: 100000),
        ahora: ahora,
      );
      expect(estado.creditoBloqueado, isFalse);
      expect(estado.creditoDisponibleCentimos, 97000);
    });

    test('sin crédito habilitado no hay bloqueo aunque haya vencido', () {
      final estado = calcularEstadoCuenta(
        pedidosConSaldo: mezcla(),
        bodega: bodegaSinCredito(),
        ahora: ahora,
      );
      expect(estado.vencidoCentimos, 12000);
      expect(estado.creditoBloqueado, isFalse);
      expect(estado.creditoDisponibleCentimos, isNull);
    });

    test('crédito habilitado sin límite y con vencido: bloqueado, disponible '
        'cero', () {
      final estado = calcularEstadoCuenta(
        pedidosConSaldo: mezcla(),
        bodega: bodegaConCredito(limite: null),
        ahora: ahora,
      );
      expect(estado.creditoBloqueado, isTrue);
      expect(estado.creditoDisponibleCentimos, 0);
    });

    test('el disponible no baja de cero', () {
      final estado = calcularEstadoCuenta(
        pedidosConSaldo: mezcla(),
        bodega: bodegaConCredito(limite: 10000),
        ahora: ahora,
      );
      expect(estado.creditoDisponibleCentimos, 0);
    });

    test('sin crédito habilitado, límite y disponible son nulos', () {
      final estado = calcularEstadoCuenta(
        pedidosConSaldo: mezcla(),
        bodega: bodegaSinCredito(),
        ahora: ahora,
      );
      expect(estado.limiteCreditoCentimos, isNull);
      expect(estado.creditoDisponibleCentimos, isNull);
      // Lo usado igual se calcula: sale de los pedidos.
      expect(estado.creditoUsadoCentimos, 22000);
    });

    test('crédito habilitado sin límite: disponible nulo, sin excepción', () {
      final estado = calcularEstadoCuenta(
        pedidosConSaldo: mezcla(),
        bodega: bodegaConCredito(limite: null),
        ahora: ahora.subtract(const Duration(days: 3)),
      );
      expect(estado.limiteCreditoCentimos, isNull);
      expect(estado.creditoDisponibleCentimos, isNull);
    });

    test('sin bodega, límite y disponible son nulos', () {
      final estado = calcularEstadoCuenta(
        pedidosConSaldo: mezcla(),
        bodega: null,
        ahora: ahora,
      );
      expect(estado.limiteCreditoCentimos, isNull);
      expect(estado.creditoDisponibleCentimos, isNull);
    });

    test('ignora cancelados y saldos en cero aunque lleguen', () {
      final estado = calcularEstadoCuenta(
        pedidosConSaldo: [
          pedidoConSaldo('f', estado: EstadoPedido.cancelado, total: 9999),
          pedidoConSaldo('g', total: 4000, saldo: 0),
        ],
        bodega: bodegaSinCredito(),
        ahora: ahora,
      );
      expect(estado.deudaCentimos, 0);
      expect(estado.porPagarAlRecibirCentimos, 0);
      expect(estado.creditoUsadoCentimos, 0);
      expect(estado.porPagar, isEmpty);
    });

    test('porPagar no incluye cancelados ni saldos en cero', () {
      final estado = calcularEstadoCuenta(
        pedidosConSaldo: mezcla(),
        bodega: bodegaConCredito(),
        ahora: ahora,
      );
      expect(estado.porPagar.map((p) => p.id).toSet(), {
        'a',
        'b',
        'c',
        'd',
        'e',
      });
    });

    test('un entregado a crédito que vence hoy no está vencido', () {
      final estado = calcularEstadoCuenta(
        pedidosConSaldo: [
          pedidoConSaldo(
            'h',
            condicion: CondicionPago.credito,
            venceEn: DateTime(2026, 12, 5),
          ),
        ],
        bodega: bodegaConCredito(),
        ahora: ahora,
      );
      expect(estado.vencidoCentimos, 0);
      expect(estado.deudaCentimos, 10000);
    });

    test('un entregado a crédito sin vence_en no está vencido', () {
      final estado = calcularEstadoCuenta(
        pedidosConSaldo: [
          pedidoConSaldo('h', condicion: CondicionPago.credito),
        ],
        bodega: bodegaConCredito(),
        ahora: ahora,
      );
      expect(estado.vencidoCentimos, 0);
    });

    test('un contado entregado no está vencido aunque tenga vence_en', () {
      final estado = calcularEstadoCuenta(
        pedidosConSaldo: [pedidoConSaldo('h', venceEn: DateTime(2026, 12, 1))],
        bodega: bodegaConCredito(),
        ahora: ahora,
      );
      expect(estado.vencidoCentimos, 0);
    });

    test('el día de hoy se cuenta en la zona del distribuidor', () {
      // 02:00 UTC del 6 dic = 9 p.m. del 5 dic en Lima.
      final estado = calcularEstadoCuenta(
        pedidosConSaldo: [
          pedidoConSaldo(
            'h',
            condicion: CondicionPago.credito,
            venceEn: DateTime(2026, 12, 5),
          ),
        ],
        bodega: bodegaConCredito(),
        ahora: DateTime.utc(2026, 12, 6, 2),
      );
      expect(estado.vencidoCentimos, 0);
    });

    test('porPagar: vencidos primero, luego vence_en y luego creación', () {
      final pedidos = [
        pedidoConSaldo(
          'sinFechaTarde',
          numero: 9,
          estado: EstadoPedido.recibido,
          creadoEn: DateTime.utc(2026, 11, 20),
        ),
        pedidoConSaldo(
          'sinFechaTemprano',
          numero: 8,
          estado: EstadoPedido.recibido,
          creadoEn: DateTime.utc(2026, 11, 10),
        ),
        pedidoConSaldo(
          'vence9',
          numero: 3,
          condicion: CondicionPago.credito,
          venceEn: DateTime(2026, 12, 9),
        ),
        pedidoConSaldo(
          'vence7',
          numero: 4,
          condicion: CondicionPago.credito,
          venceEn: DateTime(2026, 12, 7),
        ),
        pedidoConSaldo(
          'vencido3',
          numero: 5,
          condicion: CondicionPago.credito,
          venceEn: DateTime(2026, 12, 3),
        ),
        pedidoConSaldo(
          'vencido1',
          numero: 6,
          condicion: CondicionPago.credito,
          venceEn: DateTime(2026, 12, 1),
        ),
        pedidoConSaldo(
          'vence7Tarde',
          numero: 7,
          condicion: CondicionPago.credito,
          venceEn: DateTime(2026, 12, 7),
          creadoEn: DateTime.utc(2026, 11, 30),
        ),
      ];
      final estado = calcularEstadoCuenta(
        pedidosConSaldo: pedidos,
        bodega: bodegaConCredito(),
        ahora: ahora,
      );
      expect(estado.porPagar.map((p) => p.id), [
        'vencido1',
        'vencido3',
        'vence7',
        'vence7Tarde',
        'vence9',
        'sinFechaTemprano',
        'sinFechaTarde',
      ]);
    });

    test('alDia: sin deuda y sin pedidos por pagar', () {
      final vacio = calcularEstadoCuenta(
        pedidosConSaldo: const [],
        bodega: bodegaConCredito(),
        ahora: ahora,
      );
      expect(vacio.alDia, isTrue);
      expect(vacio.deudaCentimos, 0);
    });

    test('alDia es falso con un pedido por pagar aunque no haya deuda', () {
      final estado = calcularEstadoCuenta(
        pedidosConSaldo: [
          pedidoConSaldo('d', estado: EstadoPedido.recibido, total: 6290),
        ],
        bodega: bodegaSinCredito(),
        ahora: ahora,
      );
      expect(estado.deudaCentimos, 0);
      expect(estado.alDia, isFalse);
    });

    test('alDia es falso con deuda', () {
      final estado = calcularEstadoCuenta(
        pedidosConSaldo: [pedidoConSaldo('a')],
        bodega: bodegaSinCredito(),
        ahora: ahora,
      );
      expect(estado.alDia, isFalse);
    });
  });

  group('estaVencido', () {
    test('solo un entregado a crédito con vence_en anterior a hoy', () {
      final vencido = pedidoConSaldo(
        'v',
        condicion: CondicionPago.credito,
        venceEn: DateTime(2026, 12, 4),
      );
      expect(estaVencido(vencido, ahora: ahora), isTrue);
      expect(
        estaVencido(
          vencido.copyWith(estado: EstadoPedido.enCamino),
          ahora: ahora,
        ),
        isFalse,
      );
      expect(
        estaVencido(
          vencido.copyWith(condicionPago: CondicionPago.contado),
          ahora: ahora,
        ),
        isFalse,
      );
      expect(
        estaVencido(vencido.copyWith(venceEn: null), ahora: ahora),
        isFalse,
      );
    });
  });

  group('textoVencimiento', () {
    String texto(Pedido p, {DateTime? ahoraOverride}) =>
        textoVencimiento(p, ahora: ahoraOverride ?? ahora);

    test('no entregado a contado', () {
      expect(
        texto(pedidoConSaldo('x', estado: EstadoPedido.enCamino)),
        'Por pagar al recibir',
      );
    });

    test('no entregado a crédito con plazo', () {
      expect(
        texto(
          pedidoConSaldo(
            'x',
            estado: EstadoPedido.confirmado,
            condicion: CondicionPago.credito,
            plazo: 15,
          ),
        ),
        'Vence al entregar + 15 días',
      );
    });

    test('no entregado a crédito con un día de plazo, en singular', () {
      expect(
        texto(
          pedidoConSaldo(
            'x',
            estado: EstadoPedido.confirmado,
            condicion: CondicionPago.credito,
            plazo: 1,
          ),
        ),
        'Vence al entregar + 1 día',
      );
    });

    test('no entregado a crédito sin plazo', () {
      expect(
        texto(
          pedidoConSaldo(
            'x',
            estado: EstadoPedido.recibido,
            condicion: CondicionPago.credito,
          ),
        ),
        'A crédito',
      );
    });

    test('entregado a contado', () {
      expect(texto(pedidoConSaldo('x')), 'Pago pendiente');
    });

    test('entregado a crédito con vence_en futuro', () {
      expect(
        texto(
          pedidoConSaldo(
            'x',
            condicion: CondicionPago.credito,
            venceEn: DateTime(2026, 12, 8),
          ),
        ),
        'Vence 8 dic',
      );
    });

    test('entregado a crédito que vence el año siguiente lleva el año', () {
      expect(
        texto(
          pedidoConSaldo(
            'x',
            condicion: CondicionPago.credito,
            venceEn: DateTime(2027, 1, 8),
          ),
        ),
        'Vence 8 ene 2027',
      );
    });

    test('entregado a crédito que vence hoy', () {
      expect(
        texto(
          pedidoConSaldo(
            'x',
            condicion: CondicionPago.credito,
            venceEn: DateTime(2026, 12, 5),
          ),
        ),
        'Vence hoy',
      );
    });

    test('vence hoy en Lima aunque en UTC ya sea el día siguiente', () {
      expect(
        texto(
          pedidoConSaldo(
            'x',
            condicion: CondicionPago.credito,
            venceEn: DateTime(2026, 12, 5),
          ),
          ahoraOverride: DateTime.utc(2026, 12, 6, 2),
        ),
        'Vence hoy',
      );
    });

    test('vencido hace 1 día', () {
      expect(
        texto(
          pedidoConSaldo(
            'x',
            condicion: CondicionPago.credito,
            venceEn: DateTime(2026, 12, 4),
          ),
        ),
        'Vencido hace 1 día',
      );
    });

    test('vencido hace 3 días', () {
      expect(
        texto(
          pedidoConSaldo(
            'x',
            condicion: CondicionPago.credito,
            venceEn: DateTime(2026, 12, 2),
          ),
        ),
        'Vencido hace 3 días',
      );
    });

    test('entregado a crédito sin vence_en', () {
      expect(
        texto(pedidoConSaldo('x', condicion: CondicionPago.credito)),
        'A crédito',
      );
    });
  });

  test('textoMetodo', () {
    expect(textoMetodo(MetodoPago.efectivo), 'Efectivo');
    expect(textoMetodo(MetodoPago.billeteraDigital), 'Yape / Plin');
    expect(textoMetodo(MetodoPago.transferencia), 'Transferencia');
  });
}
