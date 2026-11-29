import 'dart:async';

import 'package:app_movil/src/config/rutas.dart';
import 'package:app_movil/src/features/carrito/presentation/carrito_providers.dart';
import 'package:app_movil/src/features/catalogo/domain/catalogo_repositorio.dart';
import 'package:app_movil/src/features/pedidos/presentation/lista_pedidos.dart';
import 'package:app_movil/src/features/pedidos/presentation/widgets/tarjeta_pedido.dart';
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
import 'fabricas_linea_tiempo.dart';

/// El pedido #1043 de las pruebas: 2 + 2 cajas (4 productos), S/ 162.30,
/// enviado hoy a las 9:24 a.m. (Lima).
Pedido pedido1043({EstadoPedido estado = EstadoPedido.recibido}) {
  final creado = DateTime.utc(2026, 11, 26, 14, 24);
  return pedidoConEventos(
    estado: estado,
    creadoEn: creado,
    total: 16230,
    items: [
      itemPedido('p1-caja', cantidad: 2),
      itemPedido('p2-caja', cantidad: 2, precio: 1855),
    ],
    eventos: [evento(EstadoPedido.recibido, creadoEn: creado)],
  );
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
    List<Pedido>? pedidos,
    PedidosRepositorioFijo? repositorio,
    CatalogoRepositorio? catalogo,
    ControlAcceso? control,
  }) async {
    final doble = repositorio ?? PedidosRepositorioFijo();
    if (pedidos != null) doble.listado = pedidos;
    final montado = await montarCliente(
      tester,
      repositorio: catalogo ?? CatalogoRepositorioFijo(catalogoDePrueba()),
      pedidosCreados: doble,
      ubicacion: AppRutas.pedidos,
      control: control,
    );
    return (
      pedidos: doble,
      router: montado.router,
      container: montado.container,
    );
  }

  /// Toca el chip de [etiqueta]; la fila se desliza si hace falta.
  Future<void> tocarChip(WidgetTester tester, String etiqueta) async {
    final chip = find.widgetWithText(ChoiceChip, etiqueta);
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
  }

  List<Pedido> muchos(int n) => [
    for (var i = n; i >= 1; i--)
      pedidoConEventos(
        id: 'ped-$i',
        numero: i,
        creadoEn: DateTime.utc(2026, 11, 1).add(Duration(hours: i)),
        items: [itemPedido('p1-caja', cantidad: 1)],
      ),
  ];

  testWidgets('la tarjeta muestra número, fecha, productos, total y estado', (
    tester,
  ) async {
    await montar(tester, pedidos: [pedido1043()]);

    expect(find.text('Mis pedidos'), findsOneWidget);
    expect(find.text('Pedido #1043'), findsOneWidget);
    expect(find.text('Hoy, 9:24 a.m.'), findsOneWidget);
    expect(find.text('4 productos · S/ 162.30'), findsOneWidget);
    expect(find.text('Pendiente'), findsWidgets);
    expect(find.text('Repetir'), findsOneWidget);
    expect(find.text('Ver detalle'), findsOneWidget);
  });

  testWidgets('"Pendiente" de la etiqueta se ve en la tarjeta', (tester) async {
    await montar(tester, pedidos: [pedido1043()]);

    // Una vez en el chip del filtro y otra en la tarjeta.
    expect(
      find.descendant(
        of: find.byType(TarjetaPedido),
        matching: find.text('Pendiente'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('un solo producto va en singular', (tester) async {
    await montar(
      tester,
      pedidos: [
        pedidoConEventos(
          total: 6290,
          items: [itemPedido('p1-caja', cantidad: 1)],
        ),
      ],
    );

    expect(find.text('1 producto · S/ 62.90'), findsOneWidget);
  });

  testWidgets('los filtros: Todos, Pendientes, En camino, Entregados, '
      'Cancelados', (tester) async {
    await montar(tester, pedidos: [pedido1043()]);

    for (final etiqueta in [
      'Todos',
      'Pendientes',
      'En camino',
      'Entregados',
      'Cancelados',
    ]) {
      expect(find.widgetWithText(ChoiceChip, etiqueta), findsOneWidget);
    }
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Todos'))
          .selected,
      isTrue,
    );
  });

  testWidgets('el chip "Entregados" filtra en la consulta', (tester) async {
    final entregado = pedidoConEventos(
      id: 'ped-e',
      numero: 1040,
      estado: EstadoPedido.entregado,
      total: 5000,
      items: [itemPedido('p1-caja', cantidad: 1)],
    );
    final (:pedidos, router: _, container: _) = await montar(
      tester,
      pedidos: [pedido1043(), entregado],
    );
    expect(find.text('Pedido #1043'), findsOneWidget);
    expect(find.text('Pedido #1040'), findsOneWidget);

    await tocarChip(tester, 'Entregados');

    expect(find.text('Pedido #1043'), findsNothing);
    expect(find.text('Pedido #1040'), findsOneWidget);
    expect(pedidos.llamadasListar.last.estados, {EstadoPedido.entregado});
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Entregados'))
          .selected,
      isTrue,
    );
  });

  testWidgets('vacío sin filtro: "Aún no tienes pedidos" y va al catálogo', (
    tester,
  ) async {
    final (pedidos: _, :router, container: _) = await montar(
      tester,
      pedidos: const [],
    );

    expect(find.text('Aún no tienes pedidos'), findsOneWidget);
    await tester.tap(find.text('Ir al catálogo'));
    await tester.pumpAndSettle();

    expect(router.state.matchedLocation, AppRutas.catalogo);
  });

  testWidgets('vacío con filtro: "No hay pedidos en este estado"', (
    tester,
  ) async {
    await montar(tester, pedidos: [pedido1043()]);

    await tocarChip(tester, 'Cancelados');

    expect(find.text('No hay pedidos en este estado'), findsOneWidget);
    expect(find.text('Aún no tienes pedidos'), findsNothing);
    expect(find.text('Ir al catálogo'), findsNothing);
  });

  testWidgets('"Cargar más" solo aparece si hay más y agrega la página', (
    tester,
  ) async {
    await montar(tester, pedidos: muchos(35));

    await tester.scrollUntilVisible(
      find.text('Cargar más'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Cargar más'), findsOneWidget);

    await tester.ensureVisible(find.text('Cargar más'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cargar más'));
    await tester.pumpAndSettle();

    expect(find.text('Cargar más'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Pedido #1'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Pedido #1'), findsOneWidget);
  });

  testWidgets('sin más páginas no hay "Cargar más"', (tester) async {
    await montar(tester, pedidos: muchos(5));

    expect(find.text('Cargar más'), findsNothing);
  });

  testWidgets('si "Cargar más" falla, avisa y conserva la lista', (
    tester,
  ) async {
    final (:pedidos, router: _, :container) = await montar(
      tester,
      pedidos: muchos(35),
    );
    pedidos.errorListar = Exception('sin red');

    await tester.scrollUntilVisible(
      find.text('Cargar más'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.text('Cargar más'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cargar más'));
    await tester.pumpAndSettle();

    expect(find.text('No pudimos cargar más pedidos.'), findsOneWidget);
    expect(find.text('Cargar más'), findsOneWidget);
    expect(
      container.read(listaPedidosProvider).requireValue.pedidos,
      hasLength(30),
    );
    await dejarPasarAviso(tester);
  });

  testWidgets('"Ver detalle" abre el detalle con la barra inferior', (
    tester,
  ) async {
    final (pedidos: _, :router, container: _) = await montar(
      tester,
      pedidos: [pedido1043()],
    );

    await tester.tap(find.text('Ver detalle'));
    await tester.pumpAndSettle();

    expect(router.state.matchedLocation, AppRutas.detallePedido('ped-1'));
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('"Repetir" llena el carrito y va a /carrito con el aviso', (
    tester,
  ) async {
    final (pedidos: _, :router, :container) = await montar(
      tester,
      pedidos: [pedido1043()],
    );

    await tester.tap(find.text('Repetir'));
    await tester.pumpAndSettle();

    expect(router.state.matchedLocation, AppRutas.carrito);
    expect(container.read(carritoActualProvider).cantidades, {
      'p1-caja': 2,
      'p2-caja': 2,
    });
    expect(find.text('Se agregaron 2 productos.'), findsOneWidget);
    await dejarPasarAviso(tester);
  });

  testWidgets('"Repetir" suma a lo que ya había en el carrito', (tester) async {
    final (pedidos: _, router: _, :container) = await montar(
      tester,
      pedidos: [pedido1043()],
    );
    container
        .read(carritoActualProvider.notifier)
        .agregar('p1-caja', 1, disponible: 340);

    await tester.tap(find.text('Repetir'));
    await tester.pumpAndSettle();

    expect(container.read(carritoActualProvider).cantidades, {
      'p1-caja': 3,
      'p2-caja': 2,
    });
    await dejarPasarAviso(tester);
  });

  testWidgets('"Repetir" sin nada disponible avisa y no navega', (
    tester,
  ) async {
    final (pedidos: _, :router, :container) = await montar(
      tester,
      pedidos: [
        pedidoConEventos(items: [itemPedido('vieja', cantidad: 2)]),
      ],
    );

    await tester.tap(find.text('Repetir'));
    await tester.pumpAndSettle();

    expect(router.state.matchedLocation, AppRutas.pedidos);
    expect(container.read(carritoActualProvider).lineas, 0);
    expect(
      find.text('Ningún producto de este pedido está disponible ahora.'),
      findsOneWidget,
    );
    await dejarPasarAviso(tester);
  });

  testWidgets('"Repetir" con el carrito bloqueado no hace nada y avisa', (
    tester,
  ) async {
    final (pedidos: _, :router, :container) = await montar(
      tester,
      pedidos: [pedido1043()],
    );
    container.read(carritoBloqueadoProvider.notifier).fijar(true);

    await tester.tap(find.text('Repetir'));
    await tester.pumpAndSettle();

    expect(router.state.matchedLocation, AppRutas.pedidos);
    expect(container.read(carritoActualProvider).lineas, 0);
    expect(
      find.text('Termina de comprobar tu pedido anterior antes de repetir.'),
      findsOneWidget,
    );
    await dejarPasarAviso(tester);
  });

  testWidgets('"Repetir" sin el catálogo avisa y no navega', (tester) async {
    final catalogo = CatalogoRepositorioFijo(catalogoDePrueba())
      ..error = Exception('sin red');
    final (pedidos: _, :router, :container) = await montar(
      tester,
      pedidos: [pedido1043()],
      catalogo: catalogo,
    );

    await tester.tap(find.text('Repetir'));
    await tester.pumpAndSettle();

    expect(router.state.matchedLocation, AppRutas.pedidos);
    expect(container.read(carritoActualProvider).lineas, 0);
    expect(
      find.text('No se pudo cargar el catálogo. Inténtalo de nuevo.'),
      findsOneWidget,
    );
    await dejarPasarAviso(tester);
  });

  testWidgets('un error de carga muestra "Reintentar" y recupera', (
    tester,
  ) async {
    final repositorio = PedidosRepositorioFijo()
      ..errorListar = Exception('sin red');
    await montar(tester, repositorio: repositorio);

    expect(find.text('No pudimos cargar tus pedidos.'), findsOneWidget);

    repositorio
      ..errorListar = null
      ..listado = [pedido1043()];
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(find.text('Pedido #1043'), findsOneWidget);
  });

  testWidgets('deslizar hacia abajo vuelve a consultar', (tester) async {
    final (:pedidos, router: _, container: _) = await montar(
      tester,
      pedidos: [pedido1043()],
    );
    expect(pedidos.llamadasListar, hasLength(1));

    await tester.fling(find.text('Pedido #1043'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    expect(pedidos.llamadasListar, hasLength(2));
  });

  testWidgets('si falla refrescar con pedidos ya cargados, avisa y conserva '
      'la lista', (tester) async {
    final (:pedidos, router: _, container: _) = await montar(
      tester,
      pedidos: [pedido1043()],
    );
    pedidos.errorListar = Exception('sin red');

    await tester.fling(find.text('Pedido #1043'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    expect(find.text('No se pudieron actualizar tus pedidos.'), findsOneWidget);
    expect(find.text('Pedido #1043'), findsOneWidget);
    expect(find.text('No pudimos cargar tus pedidos.'), findsNothing);
    await dejarPasarAviso(tester);
  });

  testWidgets('si un refresco falla mientras carga más, no queda girando y '
      'se puede volver a intentar', (tester) async {
    final (:pedidos, router: _, :container) = await montar(
      tester,
      pedidos: muchos(35),
    );
    await tester.scrollUntilVisible(
      find.text('Cargar más'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.text('Cargar más'));
    await tester.pumpAndSettle();
    final espera = pedidos.respuestaListar = Completer<void>();
    await tester.tap(find.text('Cargar más'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    pedidos.errorListar = Exception('sin red');
    container.invalidate(listaPedidosProvider);
    await tester.pump();
    espera.complete();
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('No se pudieron actualizar tus pedidos.'), findsOneWidget);
    expect(
      container.read(listaPedidosProvider).requireValue.pedidos,
      hasLength(30),
    );

    // Sin el error, "Cargar más" vuelve a funcionar.
    await dejarPasarAviso(tester);
    pedidos
      ..respuestaListar = null
      ..errorListar = null;
    await tester.ensureVisible(find.text('Cargar más'));
    await tester.pumpAndSettle();
    final antes = pedidos.llamadasListar.length;
    await tester.tap(find.text('Cargar más'));
    await tester.pumpAndSettle();
    expect(pedidos.llamadasListar.length, antes + 1);
  });

  testWidgets('tocar la pestaña Pedidos refresca la lista', (tester) async {
    final (:pedidos, :router, container: _) = await montar(
      tester,
      pedidos: [pedido1043()],
    );
    router.go(AppRutas.inicio);
    await tester.pumpAndSettle();
    final antes = pedidos.llamadasListar.length;

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Pedidos'),
      ),
    );
    await tester.pumpAndSettle();

    expect(router.state.matchedLocation, AppRutas.pedidos);
    expect(pedidos.llamadasListar.length, antes + 1);
  });

  testWidgets('mientras llega la lista de otro distribuidor no se ven los '
      'pedidos del anterior', (tester) async {
    final d1 = bodegaDePrueba();
    final d2 = membresia('d2').copyWith(
      clienteNegocioId: 'cn-d2',
      clienteNegocio: d1.clienteNegocio!.copyWith(
        id: 'cn-d2',
        distribuidorId: 'd2',
      ),
    );
    final control = ControlAccesoFijo(
      ConAcceso(membresias: [d1, d2], activa: d1),
    );
    final (:pedidos, router: _, :container) = await montar(
      tester,
      pedidos: [pedido1043()],
      control: control,
    );
    expect(find.text('Pedido #1043'), findsOneWidget);
    pedidos.respuestaListar = Completer<void>();

    control.fijar(ConAcceso(membresias: [d1, d2], activa: d2));
    await tester.pump();

    expect(find.text('Pedido #1043'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsWidgets);
    expect(container.read(listaPedidosProvider).isLoading, isTrue);

    pedidos.respuestaListar!.complete();
    await tester.pumpAndSettle();
    expect(pedidos.llamadasListar.last.distribuidorId, 'd2');
  });
}
