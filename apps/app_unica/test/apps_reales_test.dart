// Las dos apps de verdad dentro de la app única, sin Supabase: los dobles del
// panel son los de sus propias pruebas.
// ignore_for_file: implementation_imports

import 'package:app_movil/modulo.dart' as movil;
import 'package:app_unica/app.dart';
import 'package:app_unica/src/zona/zona_providers.dart';
import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:panel_web/src/features/clientes/presentation/clientes_providers.dart';
import 'package:panel_web/src/features/pedidos/presentation/pedidos_providers.dart';
import 'package:panel_web/src/features/productos/presentation/catalogo_providers.dart';
import 'package:panel_web/src/features/sesion/domain/acceso.dart' as panel;
import 'package:panel_web/src/features/sesion/presentation/control_acceso.dart';

import '../../panel_web/test/soporte/dobles.dart';
import '../../panel_web/test/soporte/dobles_clientes.dart';
import '../../panel_web/test/soporte/dobles_en_vivo.dart';
import '../../panel_web/test/soporte/dobles_pedidos.dart';

class _ControlMovil extends movil.ControlAcceso {
  @override
  movil.Acceso build() => const movil.SinSesion();

  void fijar(movil.Acceso acceso) => state = acceso;
}

class _ControlPanel extends ControlAccesoFalso {
  _ControlPanel() : super(const panel.SinSesion());

  void fijar(panel.Acceso acceso) => state = acceso;
}

class _SinRepositorio implements movil.MembresiasRepositorio {
  @override
  Future<List<Membresia>> listarMias() async => [];

  @override
  String? distribuidorPreferido() => null;

  @override
  Future<void> guardarDistribuidorPreferido(String distribuidorId) async {}
}

void main() {
  testWidgets('entra al panel desde el ingreso de la app, sale y vuelve a '
      'entrar', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controlMovil = _ControlMovil();
    final controlPanel = _ControlPanel();
    final leidas = MembresiasLeidas(_SinRepositorio());
    final admin = membresia('d1');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          membresiasLeidasProvider.overrideWithValue(leidas),
          usarMembresiasLeidas,
          movil.controlAccesoProvider.overrideWith(() => controlMovil),
          controlAccesoProvider.overrideWith(() => controlPanel),
          autenticacionProvider.overrideWithValue(AutenticacionDoble()),
          catalogoRepositorioProvider.overrideWithValue(CatalogoDoble()),
          clientesRepositorioProvider.overrideWithValue(ClientesDoble()),
          pedidosRepositorioProvider.overrideWithValue(PedidosDoble()),
          avisosPedidosProvider.overrideWithValue(AvisosDoble()),
          relojProvider.overrideWithValue(() => ahoraDePrueba),
        ],
        child: const AppUnica(),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> entrar() async {
      leidas.todas = [admin];
      controlMovil.fijar(movil.accesoDesde([admin], null));
      await tester.pump();
      controlPanel.fijar(accesoCon(admin));
      await tester.pumpAndSettle();
    }

    Future<void> salir() async {
      controlMovil.fijar(const movil.SinSesion());
      controlPanel.fijar(const panel.SinSesion());
      await tester.pumpAndSettle();
    }

    final ingreso = find.byType(movil.AppMovil);
    final dashboard = find.text('Dashboard');
    expect(ingreso, findsOneWidget);

    for (var vez = 1; vez <= 2; vez++) {
      await entrar();
      expect(dashboard, findsOneWidget, reason: 'entrada $vez');
      expect(ingreso, findsNothing);
      // No debe verse el aviso de la app del cliente para quien administra.
      expect(find.text('Sin acceso en la app'), findsNothing);

      await salir();
      expect(ingreso, findsOneWidget, reason: 'salida $vez');
      expect(dashboard, findsNothing);
    }
    expect(tester.takeException(), isNull);
  });
}
