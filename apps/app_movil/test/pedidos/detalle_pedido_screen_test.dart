import 'dart:async';

import 'package:app_movil/src/config/rutas.dart';
import 'package:app_movil/src/features/carrito/presentation/carrito_providers.dart';
import 'package:app_movil/src/features/catalogo/presentation/catalogo_providers.dart';
import 'package:app_movil/src/features/pagos/domain/cuenta_repositorio.dart';
import 'package:app_movil/src/features/pagos/presentation/cuenta_providers.dart';
import 'package:app_movil/src/features/pedidos/presentation/widgets/linea_tiempo_pedido.dart';
import 'package:core/core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../catalogo/montar_cliente.dart';
import '../pagos/fabricas_pagos.dart';
import '../soporte/dobles_cliente.dart';
import 'fabricas_linea_tiempo.dart';

final _creado = DateTime.utc(2026, 11, 26, 14, 24);

/// El pedido #1043: 2 cajas de Rubia + 1 de Negra, S/ 152.90, enviado hoy.
Pedido pedidoRecibido({
  EstadoPedido estado = EstadoPedido.recibido,
  CondicionPago condicion = CondicionPago.contado,
  String? nota,
  DateTime? venceEn,
}) {
  final base = pedidoConEventos(
    estado: estado,
    condicion: condicion,
    creadoEn: _creado,
    total: 15290,
    items: [
      itemPedido('p1-caja', cantidad: 2),
      itemPedido(
        'p2-caja',
        cantidad: 1,
        nombre: 'Cerveza Negra 330 ml',
        presentacion: 'Caja x 24',
        precio: 2710,
      ),
    ],
    eventos: [evento(EstadoPedido.recibido, creadoEn: _creado)],
  );
  return base.copyWith(notaCliente: nota, venceEn: venceEn);
}

void main() {
  Future<
    ({
      PedidosRepositorioFijo pedidos,
      dynamic router,
      ProviderContainer container,
    })
  >
  montar(
    WidgetTester tester, {
    PedidosRepositorioFijo? repositorio,
    String id = 'ped-1',
    CatalogoRepositorioFijo? catalogo,
    CuentaRepositorioFijo? cuenta,
  }) async {
    final doble =
        repositorio ?? PedidosRepositorioFijo(pedido: pedidoRecibido());
    final montado = await montarCliente(
      tester,
      repositorio: catalogo ?? CatalogoRepositorioFijo(catalogoDePrueba()),
      pedidosCreados: doble,
      cuenta: cuenta,
      ubicacion: AppRutas.detallePedido(id),
    );
    return (
      pedidos: doble,
      router: montado.router,
      container: montado.container,
    );
  }

  /// Baja hasta el final: los botones van después de todo el contenido.
  Future<void> irAlFinal(WidgetTester tester) async {
    await tester.fling(
      find.byType(Scrollable).first,
      const Offset(0, -3000),
      3000,
    );
    await tester.pumpAndSettle();
  }

  Future<void> abrirCancelar(WidgetTester tester) async {
    await irAlFinal(tester);
    await tester.tap(find.text('Cancelar pedido'));
    await tester.pumpAndSettle();
  }

  TextButton botonConfirmar(WidgetTester tester) => tester.widget<TextButton>(
    find.widgetWithText(TextButton, 'Confirmar cancelación'),
  );

  testWidgets('muestra encabezado, productos, totales, entrega y pago', (
    tester,
  ) async {
    final (:pedidos, router: _, container: _) = await montar(tester);

    expect(find.text('Pedido #1043'), findsOneWidget);
    expect(find.text('Hoy, 9:24 a.m.'), findsWidgets);
    expect(find.text('Pendiente'), findsWidgets);
    expect(find.text('Cerveza Rubia 630 ml'), findsOneWidget);
    expect(find.text('Caja x 12'), findsOneWidget);
    expect(find.text('2 × S/ 62.90'), findsOneWidget);
    expect(find.text('S/ 125.80'), findsOneWidget);
    expect(find.text('Cerveza Negra 330 ml'), findsOneWidget);
    expect(find.text('1 × S/ 27.10'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Total'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Reparto a Av. Los Olivos 123, Comas'), findsOneWidget);
    expect(find.text('Contado · Efectivo'), findsOneWidget);
    expect(find.text('S/ 152.90'), findsOneWidget);
    expect(pedidos.llamadasPorId, [
      (distribuidorId: 'd1', clienteId: 'cn-d1', id: 'ped-1'),
    ]);
  });

  group('pagos', () {
    /// Un pago de S/ 80.00 por Yape y otro anulado de S/ 50.00 en efectivo.
    List<PagoRecibido> pagosDelPedido() => [
      (
        pago: pagoDePrueba(
          'pg-2',
          pedidoId: 'ped-1',
          monto: 5000,
          metodo: MetodoPago.efectivo,
          anuladoEn: DateTime.utc(2026, 11, 20),
          creadoEn: DateTime.utc(2026, 11, 19, 15),
        ),
        numeroPedido: 1043,
      ),
      (
        pago: pagoDePrueba(
          'pg-1',
          pedidoId: 'ped-1',
          monto: 8000,
          referencia: '123456',
          creadoEn: DateTime.utc(2026, 11, 18, 14, 10),
        ),
        numeroPedido: 1043,
      ),
    ];

    Future<void> verPagos(WidgetTester tester) => tester.scrollUntilVisible(
      find.text('Pagos registrados'),
      200,
      scrollable: find.byType(Scrollable).first,
    );

    testWidgets('muestra fecha, método, referencia y monto de cada pago', (
      tester,
    ) async {
      final cuenta = CuentaRepositorioFijo(pagosGuardados: pagosDelPedido());
      await montar(tester, cuenta: cuenta);
      await verPagos(tester);

      expect(find.text('Pagos registrados'), findsOneWidget);
      expect(find.text('18 nov · 9:10 a.m.'), findsOneWidget);
      expect(find.text('Yape / Plin · Ref. 123456'), findsOneWidget);
      expect(find.text('S/ 80.00'), findsOneWidget);
      expect(cuenta.llamadasPagosDePedido, [
        (distribuidorId: 'd1', pedidoId: 'ped-1'),
      ]);
    });

    testWidgets('un pago anulado va tachado y dice "Anulado"; el otro no', (
      tester,
    ) async {
      await montar(
        tester,
        cuenta: CuentaRepositorioFijo(pagosGuardados: pagosDelPedido()),
      );
      await verPagos(tester);

      expect(find.text('Efectivo'), findsOneWidget);
      expect(find.text('Anulado'), findsOneWidget);
      TextDecoration? decoracion(String monto) =>
          tester.widget<Text>(find.text(monto)).style?.decoration;
      expect(decoracion('S/ 50.00'), TextDecoration.lineThrough);
      expect(decoracion('S/ 80.00'), isNot(TextDecoration.lineThrough));
    });

    testWidgets('sin pagos no hay sección', (tester) async {
      final cuenta = CuentaRepositorioFijo();
      await montar(tester, cuenta: cuenta);
      await irAlFinal(tester);

      expect(find.text('Pagos registrados'), findsNothing);
      expect(cuenta.llamadasPagosDePedido, hasLength(1));
    });

    testWidgets('si la lectura falla no hay sección y el resto sigue', (
      tester,
    ) async {
      final cuenta = CuentaRepositorioFijo(pagosGuardados: pagosDelPedido())
        ..errorPagosDePedido = Exception('sin red');
      await montar(tester, cuenta: cuenta);
      await irAlFinal(tester);

      expect(find.text('Pagos registrados'), findsNothing);
      expect(find.text('Pedido #1043'), findsOneWidget);
      expect(find.text('Repetir pedido'), findsOneWidget);
    });

    testWidgets('no muestra pagos de otra bodega', (tester) async {
      final cuenta = CuentaRepositorioFijo(
        pagosGuardados: [
          (
            pago: pagoDePrueba('pg-x', pedidoId: 'ped-1', clienteId: 'cn-otra'),
            numeroPedido: 1043,
          ),
        ],
      );
      await montar(tester, cuenta: cuenta);
      await irAlFinal(tester);

      expect(find.text('Pagos registrados'), findsNothing);
    });

    testWidgets('al deslizar para refrescar se vuelven a leer', (tester) async {
      final cuenta = CuentaRepositorioFijo();
      await montar(tester, cuenta: cuenta);
      await irAlFinal(tester);
      expect(cuenta.llamadasPagosDePedido, hasLength(1));
      expect(find.text('Pagos registrados'), findsNothing);

      cuenta.pagosGuardados = pagosDelPedido();
      // El futuro de `show` espera al refresco: se bombea sin esperarlo.
      unawaited(
        tester
            .state<RefreshIndicatorState>(find.byType(RefreshIndicator))
            .show(),
      );
      await tester.pumpAndSettle();

      expect(cuenta.llamadasPagosDePedido, hasLength(2));
      await verPagos(tester);
      expect(find.text('S/ 80.00'), findsOneWidget);
    });
  });

  testWidgets('al deslizar para refrescar también se vuelve a leer el estado '
      'de cuenta', (tester) async {
    final cuenta = CuentaRepositorioFijo();
    final (pedidos: _, router: _, :container) = await montar(
      tester,
      cuenta: cuenta,
    );
    // Como la lee quien lo muestra (Perfil o Inicio).
    container.listen(estadoCuentaProvider, (_, _) {});
    await container.read(estadoCuentaProvider.future);
    expect(cuenta.llamadasPedidos, hasLength(1));

    await tester.fling(
      find.text('Estado del pedido'),
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();

    expect(cuenta.llamadasPedidos, hasLength(2));
  });

  testWidgets('muestra la línea de tiempo', (tester) async {
    await montar(tester);

    await tester.scrollUntilVisible(
      find.byType(LineaTiempoPedido),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Confirmado por el distribuidor'), findsOneWidget);
    expect(find.text('Entregado'), findsOneWidget);
  });

  testWidgets('muestra la nota del pedido', (tester) async {
    await montar(
      tester,
      repositorio: PedidosRepositorioFijo(
        pedido: pedidoRecibido(nota: 'Tocar el timbre'),
      ),
    );

    await tester.scrollUntilVisible(
      find.text('Tocar el timbre'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Tocar el timbre'), findsOneWidget);
  });

  testWidgets('un pedido a crédito muestra saldo pendiente y vencimiento', (
    tester,
  ) async {
    final credito = pedidoRecibido(
      condicion: CondicionPago.credito,
      venceEn: DateTime(2026, 12, 11),
    ).copyWith(saldoPendienteCentimos: 10000, metodoPago: null);
    await montar(tester, repositorio: PedidosRepositorioFijo(pedido: credito));

    await tester.scrollUntilVisible(
      find.text('Saldo pendiente'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Crédito'), findsOneWidget);
    expect(find.text('S/ 100.00'), findsOneWidget);
    expect(find.text('Vence'), findsOneWidget);
    expect(find.text('11 dic'), findsOneWidget);
  });

  testWidgets('un pedido al contado no muestra saldo pendiente', (
    tester,
  ) async {
    await montar(tester);
    await tester.scrollUntilVisible(
      find.text('Total'),
      200,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.text('Saldo pendiente'), findsNothing);
    expect(find.text('Vence'), findsNothing);
  });

  group('cancelar', () {
    testWidgets('solo se ofrece con el pedido recibido', (tester) async {
      for (final estado in EstadoPedido.values) {
        await montar(
          tester,
          repositorio: PedidosRepositorioFijo(
            pedido: pedidoRecibido(estado: estado),
          ),
        );
        await irAlFinal(tester);
        expect(
          find.text('Cancelar pedido'),
          estado == EstadoPedido.recibido ? findsOneWidget : findsNothing,
          reason: '$estado',
        );
      }
    });

    testWidgets('no deja confirmar sin motivo', (tester) async {
      final (:pedidos, router: _, container: _) = await montar(tester);
      await abrirCancelar(tester);

      expect(botonConfirmar(tester).onPressed, isNull);
      await tester.enterText(find.byType(TextField), '   ');
      await tester.pump();
      expect(botonConfirmar(tester).onPressed, isNull);
      await tester.enterText(find.byType(TextField), 'Me equivoqué');
      await tester.pump();
      expect(botonConfirmar(tester).onPressed, isNotNull);
      expect(pedidos.llamadasCancelar, isEmpty);
    });

    testWidgets('el motivo no pasa de 200 caracteres', (tester) async {
      await montar(tester);
      await abrirCancelar(tester);

      await tester.enterText(find.byType(TextField), 'a' * 250);
      await tester.pump();

      final texto = tester.widget<TextField>(find.byType(TextField));
      expect(texto.controller!.text.length, 200);
    });

    testWidgets('"Volver" cierra sin cancelar', (tester) async {
      final (:pedidos, router: _, container: _) = await montar(tester);
      await abrirCancelar(tester);

      await tester.tap(find.text('Volver'));
      await tester.pumpAndSettle();

      expect(find.text('Confirmar cancelación'), findsNothing);
      expect(pedidos.llamadasCancelar, isEmpty);
    });

    testWidgets('cancela con el motivo y recarga detalle, lista y catálogo', (
      tester,
    ) async {
      final catalogo = CatalogoRepositorioFijo(catalogoDePrueba());
      final (:pedidos, router: _, :container) = await montar(
        tester,
        catalogo: catalogo,
      );
      final cargasCatalogo = catalogo.cargas;
      final lecturas = pedidos.llamadasPorId.length;
      await abrirCancelar(tester);
      await tester.enterText(find.byType(TextField), '  Me equivoqué  ');
      await tester.pump();
      pedidos.pedido = pedidoRecibido(estado: EstadoPedido.cancelado)
          .copyWith(motivoCancelacion: 'Me equivoqué');

      await tester.tap(find.text('Confirmar cancelación'));
      await tester.pumpAndSettle();

      expect(pedidos.llamadasCancelar, [
        (pedidoId: 'ped-1', motivo: 'Me equivoqué'),
      ]);
      expect(pedidos.llamadasPorId.length, lecturas + 1);
      // El catálogo (stock liberado) se vuelve a leer cuando alguien lo pide.
      await container.read(catalogoProvider.future);
      expect(catalogo.cargas, cargasCatalogo + 1);
      expect(find.text('Pedido cancelado.'), findsOneWidget);
      expect(find.text('Cancelar pedido'), findsNothing);
      expect(find.text('Cancelado'), findsWidgets);
      await dejarPasarAviso(tester);
    });

    testWidgets('la lista se vuelve a pedir al cancelar', (tester) async {
      final repositorio = PedidosRepositorioFijo(pedido: pedidoRecibido())
        ..listado = [pedidoRecibido()];
      final (:pedidos, :router, container: _) = await montar(
        tester,
        repositorio: repositorio,
        id: 'ped-1',
      );
      // Se abre la lista para que esté activa debajo del detalle.
      router.go(AppRutas.pedidos);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ver detalle'));
      await tester.pumpAndSettle();
      final consultas = pedidos.llamadasListar.length;
      await abrirCancelar(tester);
      await tester.enterText(find.byType(TextField), 'Duplicado');
      await tester.pump();
      pedidos.listado = const [];

      await tester.tap(find.text('Confirmar cancelación'));
      await tester.pumpAndSettle();
      // La lista espera, pausada bajo el detalle, a que se vuelva a ella.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(pedidos.llamadasListar.length, consultas + 1);
      expect(find.text('Pedido #1043'), findsNothing);
      await dejarPasarAviso(tester);
    });

    for (final codigo in ['P0006', '42501', 'P0002']) {
      testWidgets('$codigo avisa que ya no se puede cancelar y recarga', (
        tester,
      ) async {
        final cuenta = CuentaRepositorioFijo();
        final (:pedidos, router: _, :container) = await montar(
          tester,
          cuenta: cuenta,
        );
        container.listen(estadoCuentaProvider, (_, _) {});
        await container.read(estadoCuentaProvider.future);
        pedidos.errorCancelar = PostgrestException(
          message: 'transición no válida',
          code: codigo,
        );
        final lecturas = pedidos.llamadasPorId.length;
        await abrirCancelar(tester);
        await tester.enterText(find.byType(TextField), 'Me equivoqué');
        await tester.pump();
        pedidos.pedido = pedidoRecibido(estado: EstadoPedido.confirmado);

        await tester.tap(find.text('Confirmar cancelación'));
        await tester.pumpAndSettle();

        expect(find.text('El pedido ya no se puede cancelar.'), findsOneWidget);
        expect(pedidos.llamadasPorId.length, lecturas + 1);
        // La cancelación rechazada indica que el pedido cambió: la deuda
        // también.
        expect(cuenta.llamadasPedidos, hasLength(2));
        expect(find.text('Cancelar pedido'), findsNothing);
        await dejarPasarAviso(tester);
      });
    }

    testWidgets('otro error avisa y deja intentar de nuevo', (tester) async {
      final (:pedidos, router: _, container: _) = await montar(tester);
      pedidos.errorCancelar = Exception('sin red');
      await abrirCancelar(tester);
      await tester.enterText(find.byType(TextField), 'Me equivoqué');
      await tester.pump();

      await tester.tap(find.text('Confirmar cancelación'));
      await tester.pumpAndSettle();

      expect(
        find.text('No se pudo cancelar. Inténtalo de nuevo.'),
        findsOneWidget,
      );
      expect(find.text('Cancelar pedido'), findsOneWidget);
      await dejarPasarAviso(tester);

      pedidos.errorCancelar = null;
      await abrirCancelar(tester);
      await tester.enterText(find.byType(TextField), 'Me equivoqué');
      await tester.pump();
      await tester.tap(find.text('Confirmar cancelación'));
      await tester.pumpAndSettle();
      expect(pedidos.llamadasCancelar, hasLength(2));
      await dejarPasarAviso(tester);
    });

    testWidgets('mientras cancela, el botón se deshabilita', (tester) async {
      final (:pedidos, router: _, container: _) = await montar(tester);
      pedidos.respuestaCancelar = Completer<void>();
      await abrirCancelar(tester);
      await tester.enterText(find.byType(TextField), 'Me equivoqué');
      await tester.pump();

      await tester.tap(find.text('Confirmar cancelación'));
      await tester.pump();
      await tester.pump();

      final boton = tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, 'Cancelar pedido'),
      );
      expect(boton.onPressed, isNull);
      expect(pedidos.llamadasCancelar, hasLength(1));

      pedidos.respuestaCancelar!.complete();
      await tester.pumpAndSettle();
      expect(pedidos.llamadasCancelar, hasLength(1));
      await dejarPasarAviso(tester);
    });
  });

  group('repetir', () {
    testWidgets('llena el carrito y va a /carrito', (tester) async {
      final (pedidos: _, :router, :container) = await montar(tester);
      await irAlFinal(tester);

      await tester.tap(find.text('Repetir pedido'));
      await tester.pumpAndSettle();

      expect(router.state.matchedLocation, AppRutas.carrito);
      expect(container.read(carritoActualProvider).cantidades, {
        'p1-caja': 2,
        'p2-caja': 1,
      });
      expect(find.text('Se agregaron 2 productos.'), findsOneWidget);
      await dejarPasarAviso(tester);
    });

    testWidgets('también se puede repetir un pedido cancelado', (tester) async {
      await montar(
        tester,
        repositorio: PedidosRepositorioFijo(
          pedido: pedidoRecibido(estado: EstadoPedido.cancelado),
        ),
      );

      await irAlFinal(tester);
      expect(find.text('Repetir pedido'), findsOneWidget);
    });
  });

  testWidgets('un pedido inexistente muestra "No encontramos este pedido" y '
      'vuelve a la lista', (tester) async {
    final (pedidos: _, :router, container: _) = await montar(
      tester,
      repositorio: PedidosRepositorioFijo(),
      id: 'no-existe',
    );

    expect(find.text('No encontramos este pedido'), findsOneWidget);
    await tester.tap(find.text('Ver mis pedidos'));
    await tester.pumpAndSettle();

    expect(router.state.matchedLocation, AppRutas.pedidos);
  });

  testWidgets('un pedido de otra bodega no se muestra', (tester) async {
    await montar(
      tester,
      repositorio: PedidosRepositorioFijo(
        pedido: pedidoRecibido().copyWith(distribuidorId: 'd2'),
      ),
    );

    expect(find.text('Pedido #1043'), findsNothing);
    expect(find.text('Cerveza Rubia 630 ml'), findsNothing);
  });

  testWidgets('un error de lectura muestra "Reintentar" y recupera', (
    tester,
  ) async {
    final repositorio = PedidosRepositorioFijo(pedido: pedidoRecibido())
      ..errorPorId = Exception('sin red');
    await montar(tester, repositorio: repositorio);

    expect(find.text('No pudimos cargar el pedido.'), findsOneWidget);

    repositorio.errorPorId = null;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(find.text('Pedido #1043'), findsOneWidget);
  });

  testWidgets('deslizar hacia abajo vuelve a leer el pedido', (tester) async {
    final (:pedidos, router: _, container: _) = await montar(tester);
    expect(pedidos.llamadasPorId, hasLength(1));

    await tester.fling(
      find.text('Estado del pedido'),
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();

    expect(pedidos.llamadasPorId, hasLength(2));
  });

  testWidgets('el detalle se abre con la barra inferior y "atrás" vuelve a '
      'la lista', (tester) async {
    final llamadas = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (llamada) async {
        llamadas.add(llamada.method);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final repositorio = PedidosRepositorioFijo(pedido: pedidoRecibido())
      ..listado = [pedidoRecibido()];
    final (pedidos: _, :router, container: _) = await montar(
      tester,
      repositorio: repositorio,
    );
    router.go(AppRutas.pedidos);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver detalle'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(router.state.matchedLocation, AppRutas.pedidos);
    expect(llamadas, isNot(contains('SystemNavigator.pop')));
  });

  testWidgets('la flecha atrás del detalle vuelve a la lista', (tester) async {
    final repositorio = PedidosRepositorioFijo(pedido: pedidoRecibido())
      ..listado = [pedidoRecibido()];
    final (pedidos: _, :router, container: _) = await montar(
      tester,
      repositorio: repositorio,
    );
    router.go(AppRutas.pedidos);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver detalle'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(router.state.matchedLocation, AppRutas.pedidos);
  });

  testWidgets('/pedidos/enviado/:id no lo captura /pedidos/:id', (
    tester,
  ) async {
    final (pedidos: _, :router, container: _) = await montar(tester);

    router.go(AppRutas.pedidoEnviado('ped-1'));
    await tester.pumpAndSettle();

    expect(router.state.matchedLocation, '/pedidos/enviado/ped-1');
    expect(find.text('¡Pedido enviado!'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Pedido #1043'), findsNothing);
  });

  testWidgets('la ruta del detalle usa el id del pedido', (tester) async {
    expect(AppRutas.detallePedido('abc'), '/pedidos/abc');
  });
}
