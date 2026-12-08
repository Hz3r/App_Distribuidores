import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:panel_web/app.dart';
import 'package:panel_web/src/config/paleta_panel.dart';
import 'package:panel_web/src/config/tema_activo.dart';
import 'package:panel_web/src/features/sesion/domain/acceso.dart';
import 'package:panel_web/src/features/sesion/presentation/control_acceso.dart';
import 'package:panel_web/src/router/app_router.dart';

import '../soporte/dobles.dart';
import '../soporte/montar.dart';

const _naranja = Color(0xFFC2410C);
const _verde = Color(0xFF15803D);

/// El distribuidor `d1` con los colores de marca dados.
Distribuidor conMarca(String primario, String secundario) => membresia('d1')
    .distribuidor!
    .copyWith(
      configTema: ConfigTema(
        colorPrimario: primario,
        colorSecundario: secundario,
      ),
    );

ProviderContainer contenedorCon(Acceso acceso) {
  final contenedor = ProviderContainer(
    overrides: [
      controlAccesoProvider.overrideWith(() => ControlAccesoFalso(acceso)),
    ],
  );
  addTearDown(contenedor.dispose);
  return contenedor;
}

void main() {
  group('tema activo', () {
    test('sin sesión, los colores del diseño', () {
      final contenedor = contenedorCon(const SinSesion());

      expect(
        contenedor.read(temaActivoProvider).extension<PaletaPanel>(),
        PaletaPanel.porDefecto,
      );
    });

    test('con varios distribuidores y ninguno elegido, los del diseño', () {
      final contenedor = contenedorCon(
        ConAcceso(
          membresias: [
            membresia('d1')
                .copyWith(distribuidor: conMarca('#C2410C', '#5B21B6')),
            membresia('d2'),
          ],
          activa: null,
        ),
      );

      expect(
        contenedor.read(temaActivoProvider).colorScheme.primary,
        PaletaPanel.porDefecto.primario500,
      );
    });

    test('dentro de un distribuidor, los colores de su marca', () {
      final contenedor = contenedorCon(
        accesoCon(
          membresia('d1')
              .copyWith(distribuidor: conMarca('#C2410C', '#5B21B6')),
        ),
      );

      final tema = contenedor.read(temaActivoProvider);

      expect(
        tema.extension<PaletaPanel>(),
        PaletaPanel.desde(primario: '#C2410C', secundario: '#5B21B6'),
      );
      expect(tema.colorScheme.primary, _naranja);
    });

    test('al guardar otra marca, el tema cambia sin volver a entrar', () {
      final contenedor = contenedorCon(
        accesoCon(
          membresia('d1')
              .copyWith(distribuidor: conMarca('#C2410C', '#5B21B6')),
        ),
      );
      expect(contenedor.read(temaActivoProvider).colorScheme.primary, _naranja);

      contenedor
          .read(controlAccesoProvider.notifier)
          .actualizarDistribuidor(conMarca('#15803D', '#5B21B6'));

      expect(contenedor.read(temaActivoProvider).colorScheme.primary, _verde);
    });
  });

  testWidgets('el panel se pinta con la marca del distribuidor activo', (
    tester,
  ) async {
    late BuildContext contexto;
    final rutas = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) {
            contexto = context;
            return const SizedBox();
          },
        ),
      ],
    );
    addTearDown(rutas.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          controlAccesoProvider.overrideWith(
            () => ControlAccesoFalso(
              accesoCon(
                membresia('d1')
                    .copyWith(distribuidor: conMarca('#C2410C', '#5B21B6')),
              ),
            ),
          ),
          appRouterProvider.overrideWithValue(rutas),
        ],
        child: const PanelWeb(),
      ),
    );
    await tester.pumpAndSettle();

    expect(Theme.of(contexto).colorScheme.primary, _naranja);
    expect(PaletaPanel.de(contexto).primario500, _naranja);
  });

  testWidgets('las pruebas de pantalla montan la marca del distribuidor', (
    tester,
  ) async {
    late BuildContext contexto;

    await montarSeccion(
      tester,
      Builder(
        builder: (context) {
          contexto = context;
          return const SizedBox();
        },
      ),
      distribuidor: conMarca('#C2410C', '#5B21B6'),
    );

    expect(PaletaPanel.de(contexto).primario500, _naranja);
  });
}
