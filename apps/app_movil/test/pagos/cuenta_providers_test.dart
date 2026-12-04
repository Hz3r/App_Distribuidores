import 'dart:async';

import 'package:app_movil/src/features/carrito/domain/credito_repositorio.dart';
import 'package:app_movil/src/features/carrito/presentation/carrito_providers.dart';
import 'package:app_movil/src/features/pagos/domain/cuenta_repositorio.dart';
import 'package:app_movil/src/features/pagos/domain/estado_cuenta.dart';
import 'package:app_movil/src/features/inicio/presentation/inicio_providers.dart';
import 'package:app_movil/src/features/pagos/presentation/cuenta_providers.dart';
import 'package:app_movil/src/features/sesion/domain/acceso.dart';
import 'package:app_movil/src/features/sesion/presentation/control_acceso.dart';
import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../catalogo/montar_cliente.dart';
import '../registro/dobles.dart';
import '../sesion/acceso_fijo.dart';
import '../soporte/dobles_cliente.dart';
import 'fabricas_pagos.dart';

/// [n] pagos del más reciente (monto [n] céntimos... id `pg-n`) al más
/// antiguo (`pg-1`).
List<PagoRecibido> pagosDePrueba(int n) => [
  for (var i = n; i >= 1; i--)
    (
      pago: pagoDePrueba(
        'pg-$i',
        monto: i * 100,
        creadoEn: DateTime.utc(2026, 11, 1).add(Duration(hours: i)),
      ),
      numeroPedido: 1000 + i,
    ),
];

void main() {
  late CuentaRepositorioFijo repositorio;
  late ControlAccesoFijo control;
  late ProviderContainer container;

  final d1 = bodegaDePrueba();
  final d2 = membresia('d2').copyWith(
    clienteNegocioId: 'cn-d2',
    clienteNegocio: d1.clienteNegocio!.copyWith(
      id: 'cn-d2',
      distribuidorId: 'd2',
      creditoHabilitado: true,
      limiteCreditoCentimos: 50000,
    ),
  );

  ProviderContainer montar({CreditoRepositorio? credito}) {
    control = ControlAccesoFijo(ConAcceso(membresias: [d1, d2], activa: d1));
    final c = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        controlAccesoProvider.overrideWith(() => control),
        cuentaRepositorioProvider.overrideWithValue(repositorio),
        if (credito != null)
          creditoRepositorioProvider.overrideWithValue(credito),
        relojProvider.overrideWithValue(() => ahoraDePrueba),
      ],
    );
    addTearDown(c.dispose);
    c.read(controlAccesoProvider);
    c.listen(estadoCuentaProvider, (_, _) {});
    c.listen(listaPagosProvider, (_, _) {});
    return c;
  }

  setUp(() => repositorio = CuentaRepositorioFijo());

  group('estadoCuentaProvider', () {
    test('lee los pedidos con saldo de la membresía activa', () async {
      repositorio.pedidos = [pedidoConSaldo('a', total: 5000)];
      container = montar();

      final cuenta = await container.read(estadoCuentaProvider.future);

      expect((cuenta.distribuidorId, cuenta.clienteId), ('d1', 'cn-d1'));
      expect(cuenta.estadoA(ahoraDePrueba).deudaCentimos, 5000);
      expect(repositorio.llamadasPedidos, [
        (distribuidorId: 'd1', clienteId: 'cn-d1'),
      ]);
    });

    test('el crédito sale de la bodega activa', () async {
      repositorio.pedidos = [
        pedidoConSaldo('a', condicion: CondicionPago.credito, total: 20000),
      ];
      container = montar();
      control.fijar(ConAcceso(membresias: [d1, d2], activa: d2));

      final cuenta = await container.read(estadoCuentaProvider.future);

      expect(cuenta.distribuidorId, 'd2');
      expect(cuenta.estadoA(ahoraDePrueba).limiteCreditoCentimos, 50000);
      expect(cuenta.estadoA(ahoraDePrueba).creditoDisponibleCentimos, 30000);
      expect(repositorio.llamadasPedidos.last, (
        distribuidorId: 'd2',
        clienteId: 'cn-d2',
      ));
    });

    test('un fallo llega como error, sin reintentos', () async {
      repositorio.errorPedidos = Exception('sin red');
      container = montar();

      await expectLater(
        container.read(estadoCuentaProvider.future),
        throwsA(isA<Exception>()),
      );
      expect(repositorio.llamadasPedidos, hasLength(1));
    });

    test('el mismo valor da vencidos distintos según la hora con que se '
        'calcula (medianoche de Lima)', () async {
      repositorio.pedidos = [
        pedidoConSaldo(
          'a',
          condicion: CondicionPago.credito,
          total: 5000,
          venceEn: DateTime(2026, 12, 5),
        ),
      ];
      container = montar();
      // La bodega de d2 tiene crédito habilitado.
      control.fijar(ConAcceso(membresias: [d1, d2], activa: d2));
      final cuenta = await container.read(estadoCuentaProvider.future);
      final lecturas = repositorio.llamadasPedidos.length;

      // 5 dic, 23:59 en Lima (UTC−5) y un minuto después.
      final antes = cuenta.estadoA(DateTime.utc(2026, 12, 6, 4, 59));
      final despues = cuenta.estadoA(DateTime.utc(2026, 12, 6, 5));

      expect(antes.vencidoCentimos, 0);
      expect(antes.creditoBloqueado, isFalse);
      expect(despues.vencidoCentimos, 5000);
      expect(despues.creditoBloqueado, isTrue);
      expect(
        textoVencimiento(
          despues.porPagar.single,
          ahora: DateTime.utc(2026, 12, 6, 5),
        ),
        'Vencido hace 1 día',
      );
      // Calcular a otra hora no vuelve a leer la base.
      expect(repositorio.llamadasPedidos, hasLength(lecturas));
    });

    test(
      'invalidarCuenta vuelve a leer la deuda a crédito del carrito',
      () async {
        final credito = CreditoRepositorioFijo(1000);
        container = montar(credito: credito);
        container.listen(deudaCreditoProvider('d1', 'cn-d1'), (_, _) {});
        await container.read(deudaCreditoProvider('d1', 'cn-d1').future);
        expect(credito.lecturas, hasLength(1));

        invalidarCuenta(container.invalidate);
        await container.read(deudaCreditoProvider('d1', 'cn-d1').future);
        await container.read(estadoCuentaProvider.future);
        await container.read(listaPagosProvider.future);

        expect(credito.lecturas, hasLength(2));
        expect(repositorio.llamadasPedidos, hasLength(2));
        expect(repositorio.llamadasPagos, hasLength(2));
      },
    );

    test('pide no reintentar ningún error', () {
      expect(estadoCuentaProvider.retry!(0, Exception('x')), isNull);
      expect(listaPagosProvider.retry!(0, Exception('x')), isNull);
      expect(pagosDePedidoProvider('p').retry!(0, Exception('x')), isNull);
    });

    testWidgets('al cambiar de distribuidor no se expone el estado anterior', (
      tester,
    ) async {
      repositorio.pedidos = [pedidoConSaldo('a', total: 5000)];
      container = montar();
      await container.read(estadoCuentaProvider.future);
      final espera = repositorio.respuestaPedidos = Completer<void>();
      EstadoCuentaDe? vista;
      AsyncValue<EstadoCuentaDe>? lectura;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: Consumer(
            builder: (context, ref, _) {
              final observada = observarEstadoCuenta(ref);
              vista = observada.cuenta;
              lectura = observada.lectura;
              return const SizedBox();
            },
          ),
        ),
      );
      expect(vista?.estadoA(ahoraDePrueba).deudaCentimos, 5000);

      control.fijar(ConAcceso(membresias: [d1, d2], activa: d2));
      await tester.pump();

      expect(lectura!.isLoading, isTrue);
      expect(vista, isNull, reason: 'no muestra la deuda del anterior');

      espera.complete();
      await tester.pumpAndSettle();
      expect(vista?.distribuidorId, 'd2');
    });
  });

  group('listaPagosProvider', () {
    test('la primera página trae 30; hayMas si llegó completa', () async {
      repositorio.pagosGuardados = pagosDePrueba(45);
      container = montar();

      final pagina = await container.read(listaPagosProvider.future);

      expect(pagina.pagos, hasLength(30));
      expect(pagina.hayMas, isTrue);
      expect(pagina.cargandoMas, isFalse);
      expect((pagina.distribuidorId, pagina.clienteId), ('d1', 'cn-d1'));
      expect(repositorio.llamadasPagos, [
        (distribuidorId: 'd1', clienteId: 'cn-d1', desde: 0, cantidad: 30),
      ]);
    });

    test('una página incompleta no tiene más', () async {
      repositorio.pagosGuardados = pagosDePrueba(12);
      container = montar();

      final pagina = await container.read(listaPagosProvider.future);

      expect(pagina.hayMas, isFalse);
    });

    test('cargarMas agrega la página siguiente', () async {
      repositorio.pagosGuardados = pagosDePrueba(45);
      container = montar();
      await container.read(listaPagosProvider.future);

      final ok = await container.read(listaPagosProvider.notifier).cargarMas();

      expect(ok, isTrue);
      final pagina = container.read(listaPagosProvider).requireValue;
      expect(pagina.pagos.map((p) => p.numeroPedido), [
        for (var i = 45; i >= 1; i--) 1000 + i,
      ]);
      expect(pagina.hayMas, isFalse);
      expect(pagina.cargandoMas, isFalse);
      expect(repositorio.llamadasPagos.last.desde, 30);
    });

    test('cargarMas que repite un id ya cargado no lo duplica', () async {
      repositorio.pagosGuardados = pagosDePrueba(40);
      container = montar();
      await container.read(listaPagosProvider.future);
      // Llega un pago nuevo: todo se corre uno y el siguiente tramo repite
      // el último de la primera página.
      repositorio.pagosGuardados = [
        (
          pago: pagoDePrueba('pg-nuevo', creadoEn: DateTime.utc(2026, 12)),
          numeroPedido: 999,
        ),
        ...repositorio.pagosGuardados,
      ];

      await container.read(listaPagosProvider.notifier).cargarMas();

      final ids = container
          .read(listaPagosProvider)
          .requireValue
          .pagos
          .map((p) => p.pago.id)
          .toList();
      expect(ids, hasLength(40));
      expect(ids.toSet(), hasLength(40));
      expect(ids.contains('pg-nuevo'), isFalse);
    });

    test('cargarMas que falla conserva la lista y deja de cargar', () async {
      repositorio.pagosGuardados = pagosDePrueba(45);
      container = montar();
      await container.read(listaPagosProvider.future);
      repositorio.errorPagos = Exception('sin red');

      final ok = await container.read(listaPagosProvider.notifier).cargarMas();

      expect(ok, isFalse);
      final lectura = container.read(listaPagosProvider);
      expect(lectura.hasError, isFalse);
      expect(lectura.requireValue.pagos, hasLength(30));
      expect(lectura.requireValue.cargandoMas, isFalse);
      expect(lectura.requireValue.hayMas, isTrue);

      repositorio.errorPagos = null;
      expect(
        await container.read(listaPagosProvider.notifier).cargarMas(),
        isTrue,
      );
      expect(
        container.read(listaPagosProvider).requireValue.pagos,
        hasLength(45),
      );
    });

    test('cargarMas no hace nada si ya está cargando', () async {
      repositorio.pagosGuardados = pagosDePrueba(90);
      container = montar();
      await container.read(listaPagosProvider.future);
      repositorio.respuestaPagos = Completer<void>();

      final primera = container.read(listaPagosProvider.notifier).cargarMas();
      await Future<void>.delayed(Duration.zero);
      final segunda = await container
          .read(listaPagosProvider.notifier)
          .cargarMas();
      repositorio.respuestaPagos!.complete();
      await primera;

      expect(segunda, isTrue);
      expect(repositorio.llamadasPagos, hasLength(2));
      expect(
        container.read(listaPagosProvider).requireValue.pagos,
        hasLength(60),
      );
    });

    test('cargarMas no hace nada sin más páginas', () async {
      repositorio.pagosGuardados = pagosDePrueba(5);
      container = montar();
      await container.read(listaPagosProvider.future);

      await container.read(listaPagosProvider.notifier).cargarMas();

      expect(repositorio.llamadasPagos, hasLength(1));
    });

    test('si se refresca mientras carga más, esa página se descarta', () async {
      repositorio.pagosGuardados = pagosDePrueba(70);
      container = montar();
      await container.read(listaPagosProvider.future);
      final espera = repositorio.respuestaPagos = Completer<void>();

      final carga = container.read(listaPagosProvider.notifier).cargarMas();
      await Future<void>.delayed(Duration.zero);
      // Refresco: la lista se vuelve a pedir desde cero.
      repositorio.respuestaPagos = null;
      repositorio.pagosGuardados = pagosDePrueba(3);
      container.invalidate(listaPagosProvider);
      final refrescada = await container.read(listaPagosProvider.future);
      espera.complete();
      await carga;

      expect(refrescada.pagos, hasLength(3));
      final pagina = container.read(listaPagosProvider).requireValue;
      expect(pagina.pagos, hasLength(3));
      expect(pagina.hayMas, isFalse);
    });

    test('si cambia la identidad mientras carga más, esa página se '
        'descarta', () async {
      repositorio.pagosGuardados = pagosDePrueba(70);
      container = montar();
      await container.read(listaPagosProvider.future);
      final espera = repositorio.respuestaPagos = Completer<void>();

      final carga = container.read(listaPagosProvider.notifier).cargarMas();
      await Future<void>.delayed(Duration.zero);
      control.fijar(ConAcceso(membresias: [d1, d2], activa: d2));
      repositorio.respuestaPagos = null;
      repositorio.pagosGuardados = pagosDePrueba(2);
      espera.complete();
      await carga;
      final pagina = await container.read(listaPagosProvider.future);

      expect(pagina.distribuidorId, 'd2');
      expect(pagina.pagos, hasLength(2));
    });

    testWidgets('al cambiar de distribuidor no se expone la página anterior', (
      tester,
    ) async {
      repositorio.pagosGuardados = pagosDePrueba(3);
      container = montar();
      await container.read(listaPagosProvider.future);
      final espera = repositorio.respuestaPagos = Completer<void>();
      PaginaPagos? vista;
      AsyncValue<PaginaPagos>? lectura;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: Consumer(
            builder: (context, ref, _) {
              final observada = observarPagos(ref);
              vista = observada.pagina;
              lectura = observada.lectura;
              return const SizedBox();
            },
          ),
        ),
      );
      expect(vista?.pagos, hasLength(3));

      control.fijar(ConAcceso(membresias: [d1, d2], activa: d2));
      await tester.pump();

      expect(lectura!.isLoading, isTrue);
      expect(vista, isNull, reason: 'no muestra los pagos del anterior');

      espera.complete();
      await tester.pumpAndSettle();
      expect(vista?.distribuidorId, 'd2');
      expect(repositorio.llamadasPagos.last.clienteId, 'cn-d2');
    });

    test('un fallo de la primera página llega como error', () async {
      repositorio.errorPagos = Exception('sin red');
      container = montar();

      await expectLater(
        container.read(listaPagosProvider.future),
        throwsA(isA<Exception>()),
      );
      expect(repositorio.llamadasPagos, hasLength(1));
    });
  });

  group('pagosDePedidoProvider', () {
    test('lee los pagos del pedido con el distribuidor activo', () async {
      repositorio.pagosGuardados = [
        (pago: pagoDePrueba('a', pedidoId: 'ped-1'), numeroPedido: 1),
        (pago: pagoDePrueba('b', pedidoId: 'ped-2'), numeroPedido: 2),
      ];
      container = montar();

      final pagos = await container.read(pagosDePedidoProvider('ped-1').future);

      expect(pagos.map((p) => p.id), ['a']);
      expect(repositorio.llamadasPagosDePedido, [
        (distribuidorId: 'd1', pedidoId: 'ped-1'),
      ]);
    });
  });
}
