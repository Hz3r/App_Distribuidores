import 'package:app_movil/modulo.dart';
import 'package:app_unica/app.dart';
import 'package:app_unica/src/zona/zona_providers.dart';
import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'soporte/membresias.dart';

/// Control de acceso de la app del cliente cuyo estado fija la prueba. Al
/// entrar lee las membresías del repositorio, como el real.
class ControlFalso extends ControlAcceso {
  @override
  Acceso build() => const SinSesion();

  Future<void> entrar() async {
    state = const Cargando();
    final todas = await ref.read(membresiasRepositorioProvider).listarMias();
    state = accesoDesde(todas, null);
  }

  void fijar(Acceso acceso) => state = acceso;
}

class RepositorioFijo implements MembresiasRepositorio {
  List<Membresia> membresias = [];

  @override
  Future<List<Membresia>> listarMias() async => membresias;

  @override
  String? distribuidorPreferido() => null;

  @override
  Future<void> guardarDistribuidorPreferido(String distribuidorId) async {}
}

void main() {
  late ControlFalso control;
  late RepositorioFijo repositorio;
  late int pushQuitados;

  Future<void> montar(WidgetTester tester) async {
    control = ControlFalso();
    repositorio = RepositorioFijo();
    pushQuitados = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          membresiasLeidasProvider.overrideWithValue(
            MembresiasLeidas(repositorio),
          ),
          usarMembresiasLeidas,
          controlAccesoProvider.overrideWith(() => control),
          quitarPushProvider.overrideWithValue(() async => pushQuitados++),
        ],
        child: const AppUnica(
          cliente: MaterialApp(home: Text('app del cliente')),
          panel: MaterialApp(home: Text('panel del distribuidor')),
        ),
      ),
    );
  }

  Future<void> entrarCon(WidgetTester tester, List<Membresia> lista) async {
    repositorio.membresias = lista;
    await control.entrar();
    await tester.pumpAndSettle();
  }

  final cliente = find.text('app del cliente');
  final panel = find.text('panel del distribuidor');

  testWidgets('sin sesión muestra la app del cliente: ahí está el ingreso', (
    tester,
  ) async {
    await montar(tester);

    expect(cliente, findsOneWidget);
    expect(panel, findsNothing);
  });

  testWidgets('un administrador entra al panel y, al cerrar sesión, vuelve '
      'al ingreso', (tester) async {
    await montar(tester);

    await entrarCon(tester, [membresia(RolMembresia.admin)]);
    expect(panel, findsOneWidget);
    expect(cliente, findsNothing);

    control.fijar(const SinSesion());
    await tester.pumpAndSettle();
    expect(cliente, findsOneWidget);
    expect(panel, findsNothing);
  });

  testWidgets('una bodega entra a la app del cliente', (tester) async {
    await montar(tester);

    await entrarCon(tester, [membresia(RolMembresia.cliente)]);

    expect(cliente, findsOneWidget);
    expect(panel, findsNothing);
  });

  testWidgets('tras un administrador, la siguiente persona entra a lo suyo', (
    tester,
  ) async {
    await montar(tester);
    await entrarCon(tester, [membresia(RolMembresia.admin)]);
    control.fijar(const SinSesion());
    await tester.pumpAndSettle();

    await entrarCon(tester, [membresia(RolMembresia.cliente)]);

    expect(cliente, findsOneWidget);
  });

  testWidgets('si el acceso no se pudo cargar, queda en la app del cliente, '
      'que ofrece reintentar', (tester) async {
    await montar(tester);

    control.fijar(const ErrorAcceso('No pudimos cargar tu acceso.'));
    await tester.pumpAndSettle();

    expect(cliente, findsOneWidget);
  });

  group('con las dos cuentas', () {
    final ambas = [
      membresia(RolMembresia.admin),
      membresia(RolMembresia.cliente, distribuidorId: 'd2'),
    ];

    testWidgets('pregunta a dónde entrar; al panel, deja de recibir los '
        'avisos de la bodega', (tester) async {
      await montar(tester);
      await entrarCon(tester, ambas);
      expect(find.text('¿A dónde quieres entrar?'), findsOneWidget);
      expect(cliente, findsNothing);
      expect(panel, findsNothing);

      await tester.tap(find.text('Panel del distribuidor'));
      await tester.pumpAndSettle();

      expect(panel, findsOneWidget);
      expect(pushQuitados, 1);
    });

    testWidgets('puede entrar a comprar', (tester) async {
      await montar(tester);
      await entrarCon(tester, ambas);

      await tester.tap(find.text('Hacer pedidos'));
      await tester.pumpAndSettle();

      expect(cliente, findsOneWidget);
      expect(pushQuitados, 0);
    });

    testWidgets('al volver a ingresar, pregunta otra vez', (tester) async {
      await montar(tester);
      await entrarCon(tester, ambas);
      await tester.tap(find.text('Panel del distribuidor'));
      await tester.pumpAndSettle();
      control.fijar(const SinSesion());
      await tester.pumpAndSettle();

      await entrarCon(tester, ambas);

      expect(find.text('¿A dónde quieres entrar?'), findsOneWidget);
    });

    testWidgets('cabe en un celular chico con la letra grande', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await montar(tester);

      await entrarCon(tester, ambas);

      expect(tester.takeException(), isNull);
    });
  });
}
