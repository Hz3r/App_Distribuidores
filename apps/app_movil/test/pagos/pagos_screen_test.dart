import 'dart:async';

import 'package:app_movil/src/config/rutas.dart';
import 'package:app_movil/src/features/pagos/domain/cuenta_repositorio.dart';
import 'package:app_movil/src/features/sesion/domain/acceso.dart';
import 'package:app_movil/src/shared/tema_app.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../catalogo/montar_cliente.dart';
import '../registro/dobles.dart';
import '../sesion/acceso_fijo.dart';
import '../soporte/dobles_cliente.dart';
import 'fabricas_pagos.dart';

void main() {
  // "Ahora": 26 de noviembre de 2026, 10:00 en Lima.

  /// Deuda S/ 320.00 (el #1042 vencido hace 3 días + el #1044), un pedido por
  /// pagar al recibir de S/ 62.90 y un pedido a crédito sin entregar.
  List<Pedido> pedidosDePrueba() => [
    pedidoConSaldo(
      'ped-1042',
      numero: 1042,
      condicion: CondicionPago.credito,
      total: 20000,
      saldo: 12000,
      venceEn: DateTime(2026, 11, 23),
      creadoEn: DateTime.utc(2026, 11, 18, 15),
    ),
    pedidoConSaldo(
      'ped-1043',
      numero: 1043,
      estado: EstadoPedido.recibido,
      total: 6290,
      creadoEn: DateTime.utc(2026, 11, 25, 15),
    ),
    pedidoConSaldo(
      'ped-1044',
      numero: 1044,
      total: 20000,
      creadoEn: DateTime.utc(2026, 11, 20, 15),
    ),
    pedidoConSaldo(
      'ped-1045',
      numero: 1045,
      estado: EstadoPedido.confirmado,
      condicion: CondicionPago.credito,
      total: 5000,
      plazo: 15,
      creadoEn: DateTime.utc(2026, 11, 26, 14),
    ),
  ];

  List<PagoRecibido> pagosDePrueba() => [
    (
      pago: pagoDePrueba(
        'pg-2',
        pedidoId: 'ped-1044',
        monto: 5000,
        metodo: MetodoPago.efectivo,
        anuladoEn: DateTime.utc(2026, 11, 22),
        creadoEn: DateTime.utc(2026, 11, 21, 15),
      ),
      numeroPedido: 1044,
    ),
    (
      pago: pagoDePrueba(
        'pg-1',
        pedidoId: 'ped-1042',
        monto: 8000,
        referencia: '123456',
        creadoEn: DateTime.utc(2026, 11, 18, 14, 10),
      ),
      numeroPedido: 1042,
    ),
  ];

  Membresia conCredito() {
    final base = bodegaDePrueba();
    return base.copyWith(
      clienteNegocio: base.clienteNegocio!.copyWith(
        creditoHabilitado: true,
        limiteCreditoCentimos: 100000,
        plazoCreditoDias: 15,
      ),
    );
  }

  late CuentaRepositorioFijo cuenta;

  setUp(() => cuenta = CuentaRepositorioFijo());

  /// Monta la pantalla en un teléfono de 390 puntos de ancho y [alto] de
  /// alto: lo bastante alto para ver el resumen, los pedidos y los primeros
  /// pagos sin deslizar (con la fuente de las pruebas, el texto ocupa
  /// mucho).
  Future<GoRouter> montar(
    WidgetTester tester, {
    ControlAccesoFijo? control,
    double alto = 2400,
  }) async {
    final montado = await montarCliente(
      tester,
      repositorio: CatalogoRepositorioVacio(),
      cuenta: cuenta,
      control: control,
      ubicacion: AppRutas.pagos,
    );
    tester.view.physicalSize = Size(390 * 3, alto * 3);
    await tester.pumpAndSettle();
    return montado.router;
  }

  /// Desliza hasta que [finder] se vea completo, por encima de la barra.
  Future<void> verCompleto(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(finder, 300);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
  }

  ControlAccesoFijo accesoCon(Membresia activa, [List<Membresia>? todas]) =>
      ControlAccesoFijo(
        ConAcceso(membresias: todas ?? [activa], activa: activa),
      );

  /// El texto dentro de la fila del resumen [clave].
  Finder enResumen(String clave, String texto) => find.descendant(
    of: find.byKey(ValueKey('resumen-$clave')),
    matching: find.text(texto),
  );

  Color? colorDe(WidgetTester tester, Finder finder) =>
      tester.widget<Text>(finder).style?.color;

  group('resumen', () {
    testWidgets('muestra lo que debe, lo vencido en rojo y lo que se paga '
        'al recibir', (tester) async {
      cuenta.pedidos = pedidosDePrueba();
      await montar(tester);

      expect(find.text('Pagos y deuda'), findsOneWidget);
      expect(enResumen('deuda', 'Debes'), findsOneWidget);
      expect(enResumen('deuda', 'S/ 320.00'), findsOneWidget);
      expect(enResumen('vencido', 'Vencido'), findsOneWidget);
      final vencido = enResumen('vencido', 'S/ 120.00');
      expect(vencido, findsOneWidget);
      expect(colorDe(tester, vencido), ColoresApp.error);
      expect(
        enResumen('por-pagar-al-recibir', 'Por pagar al recibir'),
        findsOneWidget,
      );
      expect(enResumen('por-pagar-al-recibir', 'S/ 62.90'), findsOneWidget);
    });

    testWidgets('lee con la identidad de la bodega activa', (tester) async {
      cuenta.pedidos = pedidosDePrueba();
      await montar(tester);

      expect(cuenta.llamadasPedidos, [
        (distribuidorId: 'd1', clienteId: 'cn-d1'),
      ]);
      expect(cuenta.llamadasPagos.single.distribuidorId, 'd1');
      expect(cuenta.llamadasPagos.single.clienteId, 'cn-d1');
    });

    testWidgets('sin lo vencido ni lo que se paga al recibir, no muestra '
        'esas filas', (tester) async {
      cuenta.pedidos = [pedidoConSaldo('a', numero: 7, total: 5000)];
      await montar(tester);

      expect(enResumen('deuda', 'S/ 50.00'), findsOneWidget);
      expect(find.text('Vencido'), findsNothing);
      expect(find.text('Por pagar al recibir'), findsNothing);
    });

    testWidgets('la fila de crédito muestra límite, usado y disponible con '
        'crédito habilitado', (tester) async {
      // Sin nada vencido: el #1042 vence en el futuro.
      cuenta.pedidos = [
        pedidoConSaldo(
          'ped-1042',
          numero: 1042,
          condicion: CondicionPago.credito,
          total: 20000,
          saldo: 12000,
          venceEn: DateTime(2026, 11, 30),
        ),
        pedidoConSaldo(
          'ped-1045',
          numero: 1045,
          estado: EstadoPedido.confirmado,
          condicion: CondicionPago.credito,
          total: 5000,
          plazo: 15,
        ),
      ];
      await montar(tester, control: accesoCon(conCredito()));

      expect(enResumen('credito', 'Crédito'), findsOneWidget);
      expect(enResumen('credito', 'Límite'), findsOneWidget);
      expect(enResumen('credito', 'S/ 1,000.00'), findsOneWidget);
      expect(enResumen('credito', 'Usado'), findsOneWidget);
      // #1042 (S/ 120.00) + #1045 (S/ 50.00).
      expect(enResumen('credito', 'S/ 170.00'), findsOneWidget);
      expect(enResumen('credito', 'Disponible'), findsOneWidget);
      expect(enResumen('credito', 'S/ 830.00'), findsOneWidget);
      expect(find.text('Crédito bloqueado por deuda vencida'), findsNothing);
    });

    testWidgets('con deuda vencida el disponible es cero y avisa en rojo que '
        'el crédito está bloqueado', (tester) async {
      cuenta.pedidos = pedidosDePrueba(); // El #1042 venció hace 3 días.
      await montar(tester, control: accesoCon(conCredito()));

      expect(enResumen('credito', 'Disponible'), findsOneWidget);
      expect(enResumen('credito', 'S/ 0.00'), findsOneWidget);
      expect(enResumen('credito', 'S/ 830.00'), findsNothing);
      // El límite y lo usado se siguen viendo.
      expect(enResumen('credito', 'S/ 1,000.00'), findsOneWidget);
      expect(enResumen('credito', 'S/ 170.00'), findsOneWidget);
      final aviso = enResumen('credito', 'Crédito bloqueado por deuda vencida');
      expect(aviso, findsOneWidget);
      expect(colorDe(tester, aviso), ColoresApp.error);
    });

    testWidgets('sin crédito habilitado, lo vencido no muestra el bloqueo', (
      tester,
    ) async {
      cuenta.pedidos = pedidosDePrueba();
      await montar(tester);

      expect(find.text('Crédito bloqueado por deuda vencida'), findsNothing);
    });

    testWidgets('sin crédito habilitado no hay fila de crédito', (
      tester,
    ) async {
      cuenta.pedidos = pedidosDePrueba();
      await montar(tester);

      expect(find.byKey(const ValueKey('resumen-credito')), findsNothing);
      expect(find.text('Límite'), findsNothing);
    });

    testWidgets('crédito habilitado sin límite no muestra límite ni '
        'disponible', (tester) async {
      cuenta.pedidos = [
        pedidoConSaldo(
          'ped-1045',
          numero: 1045,
          estado: EstadoPedido.confirmado,
          condicion: CondicionPago.credito,
          total: 5000,
          plazo: 15,
        ),
      ];
      final base = conCredito();
      await montar(
        tester,
        control: accesoCon(
          base.copyWith(
            clienteNegocio: base.clienteNegocio!.copyWith(
              limiteCreditoCentimos: null,
            ),
          ),
        ),
      );

      expect(enResumen('credito', 'Usado'), findsOneWidget);
      expect(find.text('Límite'), findsNothing);
      expect(find.text('Disponible'), findsNothing);
    });
  });

  group('pedidos por pagar', () {
    testWidgets('cada pedido muestra saldo, total, pagado y vencimiento', (
      tester,
    ) async {
      cuenta.pedidos = pedidosDePrueba();
      await montar(tester);

      expect(find.text('Pedidos por pagar'), findsOneWidget);
      expect(find.text('Pedido #1042 · 18 nov'), findsOneWidget);
      expect(find.text('Saldo S/ 120.00'), findsOneWidget);
      expect(find.text('Total S/ 200.00 · Pagado S/ 80.00'), findsOneWidget);
      final vencimiento = find.text('Vencido hace 3 días');
      expect(vencimiento, findsOneWidget);
      expect(colorDe(tester, vencimiento), ColoresApp.error);

      expect(find.text('Pedido #1043 · 25 nov'), findsOneWidget);
      expect(find.text('Saldo S/ 62.90'), findsOneWidget);
      expect(find.text('Total S/ 62.90 · Pagado S/ 0.00'), findsOneWidget);
      expect(find.text('Por pagar al recibir'), findsWidgets);
      expect(find.text('Pago pendiente'), findsOneWidget);
      expect(find.text('Vence al entregar + 15 días'), findsOneWidget);
    });

    testWidgets('el vencimiento que no está vencido no va en rojo', (
      tester,
    ) async {
      cuenta.pedidos = pedidosDePrueba();
      await montar(tester);

      expect(
        colorDe(tester, find.text('Pago pendiente')),
        isNot(ColoresApp.error),
      );
    });

    testWidgets('van vencidos primero, luego por vence_en y creación', (
      tester,
    ) async {
      cuenta.pedidos = pedidosDePrueba();
      await montar(tester);

      double arriba(String texto) =>
          tester.getTopLeft(find.textContaining(texto)).dy;
      expect(arriba('Pedido #1042'), lessThan(arriba('Pedido #1044')));
      expect(arriba('Pedido #1044'), lessThan(arriba('Pedido #1043')));
      expect(arriba('Pedido #1043'), lessThan(arriba('Pedido #1045')));
    });

    testWidgets('tocar un pedido abre su detalle', (tester) async {
      cuenta.pedidos = pedidosDePrueba();
      final router = await montar(tester);

      await tester.tap(find.text('Pedido #1042 · 18 nov'));
      await tester.pumpAndSettle();

      expect(router.state.matchedLocation, '/pedidos/ped-1042');
    });

    testWidgets('"atrás" desde el detalle vuelve a Pagos y deuda', (
      tester,
    ) async {
      cuenta.pedidos = pedidosDePrueba();
      final router = await montar(tester);

      await tester.tap(find.text('Pedido #1042 · 18 nov'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(router.state.matchedLocation, AppRutas.pagos);
      expect(find.text('Pagos y deuda'), findsOneWidget);
    });
  });

  group('pagos recibidos', () {
    testWidgets('cada pago muestra fecha, pedido, monto, método y '
        'referencia', (tester) async {
      cuenta
        ..pedidos = pedidosDePrueba()
        ..pagosGuardados = pagosDePrueba();
      await montar(tester);

      expect(find.text('Pagos recibidos'), findsOneWidget);
      expect(find.text('18 nov · 9:10 a.m.'), findsOneWidget);
      expect(find.text('Pedido #1042'), findsOneWidget);
      expect(find.text('S/ 80.00'), findsOneWidget);
      expect(find.text('Yape / Plin · Ref. 123456'), findsOneWidget);
      expect(find.text('Efectivo'), findsOneWidget);
    });

    testWidgets('un pago anulado va tachado y dice "Anulado"; el vigente no', (
      tester,
    ) async {
      cuenta
        ..pedidos = pedidosDePrueba()
        ..pagosGuardados = pagosDePrueba();
      await montar(tester);
      expect(find.text('Anulado'), findsOneWidget);
      TextDecoration? decoracion(String texto) =>
          tester.widget<Text>(find.text(texto)).style?.decoration;
      expect(decoracion('S/ 50.00'), TextDecoration.lineThrough);
      expect(decoracion('S/ 80.00'), isNot(TextDecoration.lineThrough));
    });

    testWidgets('"Cargar más" solo aparece con más páginas y las agrega', (
      tester,
    ) async {
      cuenta.pagosGuardados = [
        for (var i = 40; i >= 1; i--)
          (
            pago: pagoDePrueba(
              'pg-$i',
              monto: i * 100,
              creadoEn: DateTime.utc(2026, 11, 1).add(Duration(hours: i)),
            ),
            numeroPedido: 2000 + i,
          ),
      ];
      await montar(tester);

      await verCompleto(tester, find.text('Cargar más'));
      expect(find.text('Pedido #2001'), findsNothing);

      await tester.tap(find.text('Cargar más'));
      await tester.pumpAndSettle();
      await verCompleto(tester, find.text('Pedido #2001'));

      expect(find.text('Pedido #2001'), findsOneWidget);
      expect(find.text('Cargar más'), findsNothing);
      expect(cuenta.llamadasPagos.last.desde, 30);
    });

    testWidgets('con una sola página no hay "Cargar más"', (tester) async {
      cuenta.pagosGuardados = pagosDePrueba();
      await montar(tester);

      expect(find.text('Cargar más'), findsNothing);
    });

    testWidgets('si falla "Cargar más", avisa y conserva la lista', (
      tester,
    ) async {
      cuenta.pagosGuardados = [
        for (var i = 40; i >= 1; i--)
          (
            pago: pagoDePrueba(
              'pg-$i',
              creadoEn: DateTime.utc(2026, 11, 1).add(Duration(hours: i)),
            ),
            numeroPedido: 2000 + i,
          ),
      ];
      await montar(tester);
      await verCompleto(tester, find.text('Cargar más'));
      cuenta.errorPagos = Exception('sin red');

      await tester.tap(find.text('Cargar más'));
      await tester.pumpAndSettle();

      expect(find.text('No pudimos cargar más pagos.'), findsOneWidget);
      expect(find.text('Cargar más'), findsOneWidget);
      expect(find.text('Pedido #2040'), findsOneWidget);
      await dejarPasarAviso(tester);
    });
  });

  group('vacíos', () {
    testWidgets('sin deuda ni pedidos por pagar dice "Estás al día"', (
      tester,
    ) async {
      await montar(tester);

      expect(find.text('Estás al día'), findsOneWidget);
      expect(find.text('Pedidos por pagar'), findsNothing);
      expect(find.text('Debes'), findsNothing);
    });

    testWidgets('sin pagos dice "Aún no tienes pagos registrados"', (
      tester,
    ) async {
      cuenta.pedidos = pedidosDePrueba();
      await montar(tester);

      expect(find.text('Aún no tienes pagos registrados'), findsOneWidget);
      expect(find.text('Cargar más'), findsNothing);
    });

    testWidgets('al día con crédito habilitado sigue mostrando el crédito', (
      tester,
    ) async {
      await montar(tester, control: accesoCon(conCredito()));

      expect(find.text('Estás al día'), findsOneWidget);
      expect(enResumen('credito', 'S/ 1,000.00'), findsNWidgets(2));
    });
  });

  group('errores', () {
    testWidgets('si falla la deuda, dice el error y "Reintentar" la vuelve '
        'a leer', (tester) async {
      cuenta
        ..pedidos = pedidosDePrueba()
        ..errorPedidos = Exception('sin red');
      await montar(tester);

      expect(
        find.text('No pudimos cargar tu estado de cuenta.'),
        findsOneWidget,
      );
      expect(find.text('Debes'), findsNothing);

      cuenta.errorPedidos = null;
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();

      expect(find.text('Reintentar'), findsNothing);
      expect(enResumen('deuda', 'S/ 320.00'), findsOneWidget);
    });

    testWidgets('si fallan solo los pagos, la deuda se ve y los pagos '
        'piden "Reintentar"', (tester) async {
      cuenta
        ..pedidos = pedidosDePrueba()
        ..pagosGuardados = pagosDePrueba()
        ..errorPagos = Exception('sin red');
      await montar(tester);

      expect(enResumen('deuda', 'S/ 320.00'), findsOneWidget);
      expect(find.text('No pudimos cargar tus pagos.'), findsOneWidget);

      cuenta.errorPagos = null;
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();

      expect(find.text('Reintentar'), findsNothing);
      expect(find.text('Anulado'), findsOneWidget);
    });
  });

  testWidgets('deslizar hacia abajo vuelve a leer la deuda y los pagos', (
    tester,
  ) async {
    cuenta.pedidos = pedidosDePrueba();
    await montar(tester, alto: 844);
    expect(cuenta.llamadasPedidos, hasLength(1));
    expect(cuenta.llamadasPagos, hasLength(1));

    cuenta.pedidos = [pedidoConSaldo('a', numero: 7, total: 5000)];
    await tester.fling(find.text('Debes'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    expect(cuenta.llamadasPedidos, hasLength(2));
    expect(cuenta.llamadasPagos, hasLength(2));
    expect(enResumen('deuda', 'S/ 50.00'), findsOneWidget);
  });

  testWidgets('"Volver" regresa al perfil', (tester) async {
    final router = await montar(tester);

    await tester.tap(find.byTooltip('Volver'));
    await tester.pumpAndSettle();

    expect(router.state.matchedLocation, AppRutas.perfil);
  });

  testWidgets('al cambiar de distribuidor no se muestran cifras del '
      'anterior', (tester) async {
    final d1 = bodegaDePrueba();
    final d2 = membresia('d2').copyWith(
      clienteNegocioId: 'cn-d2',
      clienteNegocio: d1.clienteNegocio!.copyWith(
        id: 'cn-d2',
        distribuidorId: 'd2',
      ),
    );
    final control = accesoCon(d1, [d1, d2]);
    cuenta
      ..pedidos = pedidosDePrueba()
      ..pagosGuardados = pagosDePrueba();
    await montar(tester, control: control);
    expect(enResumen('deuda', 'S/ 320.00'), findsOneWidget);

    cuenta.respuestaPedidos = Completer<void>();
    cuenta.respuestaPagos = Completer<void>();
    control.fijar(ConAcceso(membresias: [d1, d2], activa: d2));
    await tester.pump();
    await tester.pump();

    expect(find.text('S/ 320.00'), findsNothing);
    expect(find.text('Pedido #1042 · 18 nov'), findsNothing);
    expect(find.text('Pedido #1042'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsWidgets);
    expect(cuenta.llamadasPedidos.last.distribuidorId, 'd2');
    expect(cuenta.llamadasPedidos.last.clienteId, 'cn-d2');

    cuenta
      ..pedidos = [pedidoConSaldo('x', numero: 9, total: 7000)]
      ..pagosGuardados = [];
    cuenta.respuestaPedidos!.complete();
    cuenta.respuestaPagos!.complete();
    await tester.pumpAndSettle();

    expect(enResumen('deuda', 'S/ 70.00'), findsOneWidget);
    expect(find.text('S/ 320.00'), findsNothing);
  });
}
