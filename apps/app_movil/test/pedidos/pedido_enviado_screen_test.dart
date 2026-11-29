import 'package:app_movil/src/config/rutas.dart';
import 'package:app_movil/src/features/pedidos/presentation/widgets/linea_tiempo_pedido.dart';
import 'package:core/core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../catalogo/montar_cliente.dart';
import '../soporte/dobles_cliente.dart';
import 'fabricas_linea_tiempo.dart';

/// El pedido #1043 de la bodega de prueba: 2 + 1 cajas, S/ 152.90, enviado
/// hoy a las 9:24 a.m. (hora de Lima).
Pedido pedidoDePrueba() {
  final creado = DateTime.utc(2026, 11, 26, 14, 24);
  return pedidoConEventos(
    creadoEn: creado,
    total: 15290,
    items: [
      itemPedido('p1-caja', cantidad: 2),
      itemPedido('p2-caja', cantidad: 1, precio: 2710),
    ],
    eventos: [evento(EstadoPedido.recibido, creadoEn: creado)],
  );
}

void main() {
  Future<({PedidosRepositorioFijo pedidos, dynamic router})> montar(
    WidgetTester tester, {
    PedidosRepositorioFijo? pedidos,
    String id = 'ped-1',
    bool anterior = false,
  }) async {
    final repositorio =
        pedidos ?? PedidosRepositorioFijo(pedido: pedidoDePrueba());
    final montado = await montarCliente(
      tester,
      repositorio: CatalogoRepositorioFijo(catalogoDePrueba()),
      pedidosCreados: repositorio,
      ubicacion: AppRutas.pedidoEnviado(id, anterior: anterior),
    );
    return (pedidos: repositorio, router: montado.router);
  }

  testWidgets('muestra el éxito con los datos reales del pedido', (
    tester,
  ) async {
    final (:pedidos, router: _) = await montar(tester);

    expect(find.text('¡Pedido enviado!'), findsOneWidget);
    expect(
      find.text('Licores del Norte revisará y confirmará tu pedido #1043.'),
      findsOneWidget,
    );
    expect(find.text('N.º de pedido'), findsOneWidget);
    expect(find.text('#1043'), findsOneWidget);
    expect(find.text('3 productos'), findsOneWidget);
    expect(find.text('Reparto a Av. Los Olivos 123, Comas'), findsOneWidget);
    expect(find.text('Contado · Efectivo'), findsOneWidget);
    expect(find.text('S/ 152.90'), findsOneWidget);
    expect(pedidos.llamadasPorId, [
      (distribuidorId: 'd1', clienteId: 'cn-d1', id: 'ped-1'),
    ]);
  });

  testWidgets('sin el parámetro, no avisa de un pedido anterior', (
    tester,
  ) async {
    await montar(tester);

    expect(find.textContaining('Tu pedido anterior'), findsNothing);
  });

  testWidgets('si era el pedido anterior, avisa que los cambios no se '
      'incluyeron', (tester) async {
    await montar(tester, anterior: true);

    expect(
      find.text(
        'Tu pedido anterior sí se había enviado. Los cambios que hiciste '
        'después no se incluyeron.',
      ),
      findsOneWidget,
    );
    expect(find.text('¡Pedido enviado!'), findsOneWidget);
  });

  testWidgets('muestra la línea de tiempo del pedido', (tester) async {
    await montar(tester);

    expect(find.text('Estado del pedido'), findsOneWidget);
    expect(find.byType(LineaTiempoPedido), findsOneWidget);
    expect(find.text('Enviado'), findsOneWidget);
    expect(find.text('Hoy, 9:24 a.m.'), findsOneWidget);
    expect(find.text('Confirmado por el distribuidor'), findsOneWidget);
    expect(find.text('Pendiente'), findsOneWidget);
    expect(find.text('En camino'), findsOneWidget);
    expect(find.text('Entregado'), findsOneWidget);
    expect(find.text('—'), findsNWidgets(2));
  });

  testWidgets('un recojo muestra "Recojo en tienda"', (tester) async {
    final creado = DateTime.utc(2026, 11, 26, 14, 24);
    await montar(
      tester,
      pedidos: PedidosRepositorioFijo(
        pedido: pedidoConEventos(
          despacho: DespachoPedido.recojo,
          creadoEn: creado,
          items: [itemPedido('p1-caja', cantidad: 1)],
        ),
      ),
    );

    expect(find.text('Recojo en tienda'), findsOneWidget);
    expect(find.text('Listo para recoger'), findsOneWidget);
    expect(find.text('1 producto'), findsOneWidget);
  });

  testWidgets('"Ver mis pedidos" va a Pedidos', (tester) async {
    final (pedidos: _, :router) = await montar(tester);

    await tester.tap(find.text('Ver mis pedidos'));
    await tester.pumpAndSettle();

    expect(router.state.matchedLocation, AppRutas.pedidos);
  });

  testWidgets('"Seguir comprando" va al catálogo', (tester) async {
    final (pedidos: _, :router) = await montar(tester);

    await tester.tap(find.text('Seguir comprando'));
    await tester.pumpAndSettle();

    expect(router.state.matchedLocation, AppRutas.catalogo);
  });

  testWidgets('sin barra inferior', (tester) async {
    await montar(tester);

    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('si el pedido no se puede leer, sigue el éxito y los botones', (
    tester,
  ) async {
    await montar(
      tester,
      pedidos: PedidosRepositorioFijo()..errorPorId = Exception('sin red'),
    );

    expect(find.text('¡Pedido enviado!'), findsOneWidget);
    expect(
      find.text('Licores del Norte revisará y confirmará tu pedido.'),
      findsOneWidget,
    );
    expect(find.text('Ver mis pedidos'), findsOneWidget);
    expect(find.text('Seguir comprando'), findsOneWidget);
    expect(find.text('N.º de pedido'), findsNothing);
  });

  testWidgets('si el pedido no existe, sigue el éxito y los botones', (
    tester,
  ) async {
    await montar(tester, pedidos: PedidosRepositorioFijo());

    expect(find.text('¡Pedido enviado!'), findsOneWidget);
    expect(find.text('Ver mis pedidos'), findsOneWidget);
    expect(find.text('Seguir comprando'), findsOneWidget);
  });

  testWidgets('un pedido de otra bodega no se muestra', (tester) async {
    final ajeno = pedidoDePrueba().copyWith(distribuidorId: 'd2');
    await montar(tester, pedidos: PedidosRepositorioFijo(pedido: ajeno));

    expect(find.text('¡Pedido enviado!'), findsOneWidget);
    expect(find.text('#1043'), findsNothing);
    expect(find.text('Estado del pedido'), findsNothing);
  });

  testWidgets('"atrás" no vuelve al carrito', (tester) async {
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
    final (pedidos: _, :router) = await montar(tester);
    router.go(AppRutas.carrito);
    await tester.pumpAndSettle();
    router.go(AppRutas.pedidoEnviado('ped-1'));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(router.state.matchedLocation, isNot(AppRutas.carrito));
    expect(router.state.matchedLocation, AppRutas.inicio);
    expect(llamadas, isNot(contains('SystemNavigator.pop')));
  });
}
