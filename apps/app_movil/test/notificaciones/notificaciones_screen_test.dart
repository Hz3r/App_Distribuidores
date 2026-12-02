import 'package:app_movil/src/config/rutas.dart';
import 'package:app_movil/src/features/notificaciones/data/notificaciones_repositorio_supabase.dart';
import 'package:app_movil/src/features/notificaciones/domain/notificaciones_repositorio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../catalogo/montar_cliente.dart';
import '../soporte/dobles_cliente.dart';
import '../soporte/fabricas_cliente.dart';

void main() {
  late NotificacionesRepositorioFijo notificaciones;
  late GoRouter router;

  setUp(() {
    notificaciones = NotificacionesRepositorioFijo([
      notificacionDePrueba(
        'n3',
        titulo: 'Pedido #8 en camino',
        pedidoId: 'ped-8',
      ),
      notificacionDePrueba('n2'),
      notificacionDePrueba(
        'n1',
        titulo: 'Pedido #6 entregado',
        cuerpo: 'Gracias por tu compra.',
        pedidoId: 'ped-6',
        leida: true,
        creadoEn: DateTime.utc(2026, 11, 20, 15),
      ),
    ]);
  });

  Future<void> montar(
    WidgetTester tester, {
    String ubicacion = AppRutas.notificaciones,
  }) async {
    final montado = await montarCliente(
      tester,
      repositorio: CatalogoRepositorioFijo(catalogoDePrueba()),
      notificaciones: notificaciones,
      ubicacion: ubicacion,
    );
    router = montado.router;
  }

  Future<void> tocar(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  group('campana del inicio', () {
    testWidgets('muestra cuántas hay sin leer y abre la pantalla', (
      tester,
    ) async {
      await montar(tester, ubicacion: AppRutas.inicio);

      expect(find.byTooltip('Notificaciones: 2 sin leer'), findsOneWidget);
      expect(
        find.descendant(of: find.byType(Badge), matching: find.text('2')),
        findsOneWidget,
      );

      await tocar(tester, find.byTooltip('Notificaciones: 2 sin leer'));

      expect(router.state.matchedLocation, AppRutas.notificaciones);
      expect(find.text('Pedido #8 en camino'), findsOneWidget);

      // Atrás vuelve al inicio.
      await tocar(tester, find.byTooltip('Volver'));
      expect(router.state.matchedLocation, AppRutas.inicio);
    });

    testWidgets('sin nada por leer no lleva número', (tester) async {
      notificaciones.notificaciones = [notificacionDePrueba('n1', leida: true)];
      await montar(tester, ubicacion: AppRutas.inicio);

      expect(find.byTooltip('Notificaciones'), findsOneWidget);
      expect(find.byType(Badge), findsNothing);
    });

    testWidgets('si no se pueden leer, la campana igual abre la pantalla', (
      tester,
    ) async {
      notificaciones.error = Exception('sin red');
      await montar(tester, ubicacion: AppRutas.inicio);

      await tocar(tester, find.byTooltip('Notificaciones'));

      expect(
        find.text('No pudimos cargar tus notificaciones.'),
        findsOneWidget,
      );
    });

    testWidgets('al llegar una nueva, el número se actualiza solo', (
      tester,
    ) async {
      await montar(tester, ubicacion: AppRutas.inicio);
      expect(find.byTooltip('Notificaciones: 2 sin leer'), findsOneWidget);

      notificaciones.notificaciones = [
        notificacionDePrueba('n4', titulo: 'Pedido #9 confirmado'),
        ...notificaciones.notificaciones,
      ];
      notificaciones.llegaNueva();
      await tester.pumpAndSettle();

      expect(find.byTooltip('Notificaciones: 3 sin leer'), findsOneWidget);
    });
  });

  testWidgets('lista los avisos, del más nuevo al más antiguo, y marca los '
      'nuevos', (tester) async {
    await montar(tester);

    expect(find.text('Notificaciones'), findsOneWidget);
    expect(find.text('Pedido #8 en camino'), findsOneWidget);
    expect(find.text('Pedido #7 confirmado'), findsOneWidget);
    expect(find.text('Tu distribuidor confirmó tu pedido.'), findsNWidgets(2));
    expect(find.text('Pedido #6 entregado'), findsOneWidget);
    // "Ahora" de las pruebas: 26 nov 2026, 10:00 a.m. en Lima.
    expect(find.text('Hoy, 8:00 a.m. · Nueva'), findsNWidgets(2));
    expect(find.text('20 nov · 10:00 a.m.'), findsOneWidget);
    expect(find.text('Marcar leídas'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Pedido #8 en camino')).dy,
      lessThan(tester.getTopLeft(find.text('Pedido #6 entregado')).dy),
    );
  });

  testWidgets('tocar un aviso lo marca como leído y abre su pedido', (
    tester,
  ) async {
    await montar(tester);

    await tocar(tester, find.text('Pedido #8 en camino'));

    expect(notificaciones.marcadas, [
      ['n3'],
    ]);
    expect(router.state.matchedLocation, AppRutas.detallePedido('ped-8'));
  });

  testWidgets('tocar uno ya leído solo abre su pedido', (tester) async {
    await montar(tester);

    await tocar(tester, find.text('Pedido #6 entregado'));

    expect(notificaciones.marcadas, isEmpty);
    expect(router.state.matchedLocation, AppRutas.detallePedido('ped-6'));
  });

  testWidgets('"Marcar leídas" las marca todas y desaparece', (tester) async {
    await montar(tester);

    await tocar(tester, find.text('Marcar leídas'));

    expect(notificaciones.marcadas, [null]);
    expect(find.textContaining('· Nueva'), findsNothing);
    expect(find.text('Marcar leídas'), findsNothing);
  });

  testWidgets('sin avisos lo explica', (tester) async {
    notificaciones.notificaciones = [];
    await montar(tester);

    expect(find.textContaining('Aún no tienes notificaciones.'), findsOne);
    expect(find.text('Marcar leídas'), findsNothing);
  });

  testWidgets('si no cargan, "Reintentar" las vuelve a leer', (tester) async {
    notificaciones.error = Exception('sin red');
    await montar(tester);

    expect(find.text('No pudimos cargar tus notificaciones.'), findsOneWidget);

    notificaciones.error = null;
    await tocar(tester, find.text('Reintentar'));

    expect(find.text('Pedido #8 en camino'), findsOneWidget);
  });

  group('dominio', () {
    test('sinLeer cuenta solo las no leídas', () {
      expect(sinLeer(notificaciones.notificaciones), 2);
      expect(sinLeer(const []), 0);
    });

    test('la insignia dice el número, "9+" o nada', () {
      expect(textoInsignia(0), isNull);
      expect(textoInsignia(1), '1');
      expect(textoInsignia(9), '9');
      expect(textoInsignia(10), '9+');
    });

    test('los parámetros de marcar_notificaciones_leidas', () {
      expect(parametrosMarcarLeidas(distribuidorId: 'd1'), {
        'p_distribuidor_id': 'd1',
      });
      expect(parametrosMarcarLeidas(distribuidorId: 'd1', ids: ['n1']), {
        'p_distribuidor_id': 'd1',
        'p_ids': ['n1'],
      });
    });
  });
}
