import 'package:core/core.dart';
import 'package:flutter/rendering.dart' show RenderStack;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:panel_web/src/config/rutas.dart';
import 'package:panel_web/src/config/tema_panel.dart';
import 'package:panel_web/src/features/clientes/presentation/clientes_providers.dart';
import 'package:panel_web/src/features/pedidos/domain/pedidos_en_vivo.dart';
import 'package:panel_web/src/features/pedidos/presentation/avisos_pedidos_nuevos.dart';
import 'package:panel_web/src/features/pedidos/presentation/pedidos_providers.dart';
import 'package:panel_web/src/features/sesion/domain/acceso.dart';
import 'package:panel_web/src/features/sesion/presentation/control_acceso.dart';
import 'package:panel_web/src/shared/widgets/panel_shell.dart';

import '../soporte/dobles.dart';
import '../soporte/dobles_clientes.dart';
import '../soporte/dobles_en_vivo.dart';
import '../soporte/dobles_pedidos.dart';

/// Repositorios dobles que usa el marco: conteo de pedidos, avisos en vivo y
/// nombres de clientes.
List<Override> doblesDelMarco({
  PedidosDoble? pedidos,
  AvisosDoble? avisos,
  ClientesDoble? clientes,
}) => [
  pedidosRepositorioProvider.overrideWithValue(pedidos ?? PedidosDoble()),
  avisosPedidosProvider.overrideWithValue(avisos ?? AvisosDoble()),
  clientesRepositorioProvider.overrideWithValue(clientes ?? ClientesDoble()),
];

Future<ControlAccesoFalso> montar(
  WidgetTester tester,
  Acceso acceso, {
  Size tamano = const Size(1440, 900),
  String ubicacion = AppRutas.pedidos,
  PaletaPanel paleta = PaletaPanel.porDefecto,
}) async {
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final control = ControlAccesoFalso(acceso);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        controlAccesoProvider.overrideWith(() => control),
        autenticacionProvider.overrideWithValue(AutenticacionDoble()),
        ...doblesDelMarco(),
      ],
      child: MaterialApp(
        theme: temaPanel(paleta),
        home: PanelShell(
          ubicacion: ubicacion,
          child: const Text('contenido de la sección'),
        ),
      ),
    ),
  );
  return control;
}

void main() {
  testWidgets('el admin ve las 8 secciones, su distribuidor y su cuenta', (
    tester,
  ) async {
    await montar(tester, accesoCon(membresia('d1')));

    for (final etiqueta in [
      'Dashboard',
      'Productos',
      'Disponibilidad',
      'Clientes',
      'Invitaciones',
      'Pedidos',
      'Reportes',
      'Configuración',
    ]) {
      expect(find.text(etiqueta), findsOneWidget, reason: etiqueta);
    }
    expect(find.text('Distribuidor d1'), findsOneWidget);
    expect(find.text('Activo'), findsOneWidget);
    expect(find.text('admin@ejemplo.com'), findsOneWidget);
    expect(find.text('Administrador'), findsOneWidget);
    expect(find.text('contenido de la sección'), findsOneWidget);
  });

  testWidgets('el vendedor no ve Configuración', (tester) async {
    await montar(
      tester,
      accesoCon(membresia('d1', rol: RolMembresia.vendedor)),
    );

    expect(find.text('Configuración'), findsNothing);
    expect(find.text('Pedidos'), findsOneWidget);
    expect(find.text('Vendedor'), findsOneWidget);
  });

  testWidgets('Cerrar sesión usa el control de acceso', (tester) async {
    final control = await montar(tester, accesoCon(membresia('d1')));

    await tester.tap(find.byTooltip('Cerrar sesión'));
    await tester.pump();

    expect(control.cierres, 1);
  });

  testWidgets('con un solo distribuidor no ofrece cambiarlo', (tester) async {
    await montar(tester, accesoCon(membresia('d1')));

    expect(find.byTooltip('Cambiar de distribuidor'), findsNothing);
  });

  testWidgets('con varios distribuidores ofrece cambiarlo', (tester) async {
    final d1 = membresia('d1');
    await montar(
      tester,
      ConAcceso(membresias: [d1, membresia('d2')], activa: d1),
    );

    expect(find.byTooltip('Cambiar de distribuidor'), findsOneWidget);
  });

  testWidgets('distribuidor suspendido: avisa que no entran pedidos nuevos', (
    tester,
  ) async {
    await montar(
      tester,
      accesoCon(
        membresia('d1', estadoDistribuidor: EstadoDistribuidor.suspendido),
      ),
    );

    expect(
      find.textContaining('tus clientes no pueden hacer pedidos nuevos'),
      findsOneWidget,
    );
  });

  testWidgets('Mi cuenta no está en la lista del menú: la abre la tarjeta '
      'de la persona', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    GoRoute ruta(String camino) => GoRoute(
      path: camino,
      builder: (_, state) => PanelShell(
        ubicacion: state.matchedLocation,
        child: Text('sección $camino'),
      ),
    );
    final router = GoRouter(
      initialLocation: AppRutas.pedidos,
      routes: [ruta(AppRutas.pedidos), ruta(AppRutas.cuenta)],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          controlAccesoProvider.overrideWith(
            () => ControlAccesoFalso(
              accesoCon(membresia('d1', rol: RolMembresia.vendedor)),
            ),
          ),
          autenticacionProvider.overrideWithValue(AutenticacionDoble()),
          ...doblesDelMarco(),
        ],
        child: MaterialApp.router(theme: temaPanel(), routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mi cuenta'), findsNothing);

    await tester.tap(find.byTooltip('Mi cuenta'));
    await tester.pumpAndSettle();

    expect(find.text('sección ${AppRutas.cuenta}'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel(RegExp('admin@ejemplo.com'))),
      isSemantics(isSelected: true, isButton: true),
    );
  });

  group('colores de la marca en el menú', () {
    final amarillo = PaletaPanel.desde(
      primario: '#FACC15',
      secundario: '#14B8A6',
    );
    final naranja = PaletaPanel.desde(
      primario: '#C2410C',
      secundario: '#5B21B6',
    );
    Color? colorDelTexto(WidgetTester tester, String texto) =>
        tester.widget<Text>(find.text(texto)).style?.color;

    testWidgets('con una marca clara, la tarjeta de la cuenta abierta lleva '
        'texto oscuro: va sobre el color principal', (tester) async {
      await montar(
        tester,
        accesoCon(membresia('d1')),
        ubicacion: AppRutas.cuenta,
        paleta: amarillo,
      );

      expect(
        colorDelTexto(tester, 'admin@ejemplo.com'),
        ColoresPanel.neutro900,
      );
      expect(colorDelTexto(tester, 'Administrador'), ColoresPanel.neutro700);
      expect(colorDelTexto(tester, 'A'), ColoresPanel.neutro900);
      expect(
        tester.widget<Icon>(find.byIcon(Icons.logout_rounded)).color,
        ColoresPanel.neutro700,
      );
    });

    testWidgets('con una marca clara, la tarjeta de la cuenta sin abrir sigue '
        'en blanco: va sobre el tono oscuro', (tester) async {
      await montar(tester, accesoCon(membresia('d1')), paleta: amarillo);

      expect(colorDelTexto(tester, 'admin@ejemplo.com'), ColoresPanel.blanco);
      expect(colorDelTexto(tester, 'Administrador'), ColoresPanel.neutro300);
      // La inicial va sobre el círculo del color principal.
      expect(colorDelTexto(tester, 'A'), ColoresPanel.neutro900);
    });

    testWidgets('con una marca oscura, la tarjeta de la cuenta abierta sigue '
        'en blanco', (tester) async {
      await montar(
        tester,
        accesoCon(membresia('d1')),
        ubicacion: AppRutas.cuenta,
        paleta: naranja,
      );

      expect(colorDelTexto(tester, 'admin@ejemplo.com'), ColoresPanel.blanco);
      expect(colorDelTexto(tester, 'Administrador'), ColoresPanel.neutro300);
      expect(colorDelTexto(tester, 'A'), ColoresPanel.blanco);
    });

    testWidgets('sin logo, el ícono del negocio se lee sobre el recuadro del '
        'color secundario', (tester) async {
      await montar(tester, accesoCon(membresia('d1')), paleta: naranja);

      final icono = find.descendant(
        of: find.byWidgetPredicate(
          (w) =>
              w is Container &&
              (w.decoration as BoxDecoration?)?.color ==
                  naranja.acentoSobreOscuro,
        ),
        matching: find.byIcon(Icons.storefront_outlined),
      );
      expect(tester.widget<Icon>(icono).color, naranja.primario900);
    });
  });

  testWidgets('con logo, el menú lo muestra en lugar del ícono', (
    tester,
  ) async {
    final m = membresia('d1');
    await montar(
      tester,
      accesoCon(
        m.copyWith(
          distribuidor: m.distribuidor!.copyWith(
            configTema: const ConfigTema(
              nombre: 'Licores',
              logoUrl: 'https://demo.supabase.co/logo.png',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Licores'), findsOneWidget);
    expect(
      tester.widget<Image>(find.byType(Image)).semanticLabel,
      'Logo de Licores',
    );
    // Sin red en las pruebas el logo no carga: queda el ícono de siempre.
    expect(
      find.descendant(
        of: find.byType(Image),
        matching: find.byIcon(Icons.storefront_outlined),
      ),
      findsOneWidget,
    );
  });

  testWidgets('en pantalla angosta el menú va en un cajón', (tester) async {
    await montar(
      tester,
      accesoCon(membresia('d1')),
      tamano: const Size(600, 900),
    );

    // Sin abrir el cajón solo está el nombre del negocio en la barra.
    expect(find.text('Distribuidor d1'), findsOneWidget);
    expect(find.text('Pedidos'), findsNothing);
    expect(find.text('Dashboard'), findsNothing);

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();

    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Pedidos'), findsOneWidget);
    expect(find.text('Configuración'), findsOneWidget);
  });

  group('en un celular Android', () {
    /// El marco con rutas reales, como en la app, en [inicial].
    Future<GoRouter> montarConRutas(WidgetTester tester, String inicial) async {
      tester.view.physicalSize = const Size(390, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final router = GoRouter(
        initialLocation: inicial,
        routes: [
          ShellRoute(
            builder: (_, state, child) =>
                PanelShell(ubicacion: state.matchedLocation, child: child),
            routes: [
              for (final ruta in [AppRutas.dashboard, AppRutas.pedidos])
                GoRoute(path: ruta, builder: (_, _) => Text('sección $ruta')),
              GoRoute(
                path: AppRutas.clientes,
                builder: (_, _) => const Text('lista de clientes'),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (_, _) => const Text('ficha del cliente'),
                  ),
                ],
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            controlAccesoProvider.overrideWith(
              () => ControlAccesoFalso(accesoCon(membresia('d1'))),
            ),
            autenticacionProvider.overrideWithValue(AutenticacionDoble()),
            ...doblesDelMarco(),
          ],
          child: MaterialApp.router(theme: temaPanel(), routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      return router;
    }

    /// Botón atrás. Devuelve si la app lo atendió; si no, Android la cierra.
    Future<bool> atras(WidgetTester tester) async {
      final atendido = await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      return atendido;
    }

    testWidgets('atrás desde una sección lleva al Dashboard y, desde ahí, '
        'sale', (tester) async {
      await montarConRutas(tester, AppRutas.pedidos);

      expect(await atras(tester), isTrue);
      expect(find.text('sección ${AppRutas.dashboard}'), findsOneWidget);

      expect(await atras(tester), isFalse);
    });

    testWidgets('atrás con el menú abierto solo cierra el menú', (
      tester,
    ) async {
      await montarConRutas(tester, AppRutas.pedidos);
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      expect(find.text('Reportes'), findsOneWidget);

      expect(await atras(tester), isTrue);

      expect(find.text('Reportes'), findsNothing);
      expect(find.text('sección ${AppRutas.pedidos}'), findsOneWidget);
    });

    testWidgets('atrás desde la ficha de un cliente vuelve a la lista', (
      tester,
    ) async {
      await montarConRutas(tester, '${AppRutas.clientes}/c1');
      expect(find.text('ficha del cliente'), findsOneWidget);

      expect(await atras(tester), isTrue);

      expect(find.text('lista de clientes'), findsOneWidget);
    });

    testWidgets('la barra inferior del teléfono no tapa la sección', (
      tester,
    ) async {
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 48);
      tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 48);
      await montar(
        tester,
        accesoCon(membresia('d1')),
        tamano: const Size(390, 800),
      );

      final contexto = tester.element(find.text('contenido de la sección'));
      final caja = contexto.findAncestorRenderObjectOfType<RenderStack>()!;
      final abajo = caja.localToGlobal(Offset(0, caja.size.height)).dy;
      expect(abajo, lessThanOrEqualTo(800 - 48));
    });
  });

  group('pedidos en vivo', () {
    /// Marco con rutas reales de Dashboard y Pedidos, para probar "Ver".
    Future<(GoRouter, AvisosDoble)> montarConRutas(
      WidgetTester tester, {
      required PedidosDoble pedidos,
    }) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final avisos = AvisosDoble();
      GoRoute ruta(String camino) => GoRoute(
        path: camino,
        builder: (_, state) => PanelShell(
          ubicacion: state.matchedLocation,
          child: Text('sección $camino'),
        ),
      );
      final router = GoRouter(
        initialLocation: AppRutas.dashboard,
        routes: [ruta(AppRutas.dashboard), ruta(AppRutas.pedidos)],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            controlAccesoProvider.overrideWith(
              () => ControlAccesoFalso(accesoCon(membresia('d1'))),
            ),
            autenticacionProvider.overrideWithValue(AutenticacionDoble()),
            ...doblesDelMarco(
              pedidos: pedidos,
              avisos: avisos,
              clientes: ClientesDoble(
                clientes: [cliente('c1', nombre: 'Bodega El Roble')],
              ),
            ),
          ],
          child: MaterialApp.router(theme: temaPanel(), routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      return (router, avisos);
    }

    String tituloDePestana(WidgetTester tester) =>
        tester.widget<Title>(find.byType(Title).last).title;

    testWidgets('Pedidos lleva la insignia de los por confirmar y la pestaña '
        'del navegador también', (tester) async {
      await montarConRutas(
        tester,
        pedidos: PedidosDoble(
          pedidos: [
            pedido('a', numero: 1043),
            pedido('b', numero: 1042),
            pedido('c', numero: 1041, estado: EstadoPedido.entregado),
          ],
        ),
      );

      expect(find.bySemanticsLabel('Pedidos, 2 por confirmar'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(tituloDePestana(tester), '(2) Panel del distribuidor');
    });

    testWidgets('sin pendientes no hay insignia y el título queda igual', (
      tester,
    ) async {
      await montarConRutas(tester, pedidos: PedidosDoble());

      expect(find.bySemanticsLabel(RegExp('por confirmar')), findsNothing);
      expect(tituloDePestana(tester), 'Panel del distribuidor');
    });

    const pedidoDeBodega = PedidoNuevo(
      id: 'n',
      numero: 1045,
      clienteId: 'c1',
      creadoPor: 'bodega',
      totalCentimos: 7268,
      despacho: DespachoPedido.recojo,
    );

    testWidgets('un pedido de una bodega se avisa con su nombre, su total y '
        'cómo se entrega; "Ver pedido" lo abre en Pedidos', (tester) async {
      final pedidos = PedidosDoble();
      final (router, avisos) = await montarConRutas(tester, pedidos: pedidos);

      pedidos.pedidos = [pedido('n', numero: 1045)];
      avisos.emitir(pedidoDeBodega);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Pedido nuevo #1045'), findsOneWidget);
      expect(find.text('Bodega El Roble'), findsOneWidget);
      expect(find.text('S/ 72.68 · Recoge en tienda'), findsOneWidget);
      expect(tituloDePestana(tester), '(1) Panel del distribuidor');

      await tester.tap(find.widgetWithText(FilledButton, 'Ver pedido'));
      await tester.pumpAndSettle();

      expect(find.text('sección ${AppRutas.pedidos}'), findsOneWidget);
      final contenedor = ProviderScope.containerOf(
        tester.element(find.byType(PanelShell)),
      );
      expect(contenedor.read(pedidoPorAbrirProvider)?.id, 'n');
      // Atendido: el aviso ya no hace falta.
      expect(find.text('Pedido nuevo #1045'), findsNothing);
    });

    testWidgets('el aviso se desvanece solo a los pocos segundos, aunque '
        'tenga un botón', (tester) async {
      final (_, avisos) = await montarConRutas(tester, pedidos: PedidosDoble());

      avisos.emitir(pedidoDeBodega);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Pedido nuevo #1045'), findsOneWidget);

      // Sigue ahí justo antes de cumplirse el tiempo.
      await tester.pump(
        AvisosPedidosNuevos.duracion - const Duration(seconds: 1),
      );
      expect(find.text('Pedido nuevo #1045'), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Pedido nuevo #1045'), findsNothing);
    });

    testWidgets('cerrar el aviso lo quita sin cambiar de sección', (
      tester,
    ) async {
      final (router, avisos) = await montarConRutas(
        tester,
        pedidos: PedidosDoble(),
      );

      avisos.emitir(pedidoDeBodega);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.byTooltip('Cerrar aviso'));
      await tester.pumpAndSettle();
      expect(find.text('Pedido nuevo #1045'), findsNothing);
      // Cerrarlo no lleva a ningún lado.
      expect(find.text('sección ${AppRutas.dashboard}'), findsOneWidget);
      expect(router.state.matchedLocation, AppRutas.dashboard);
    });

    testWidgets('si llegan muchos pedidos juntos, se ven los tres más '
        'recientes', (tester) async {
      final (_, avisos) = await montarConRutas(tester, pedidos: PedidosDoble());

      for (var n = 1; n <= 4; n++) {
        avisos.emitir(
          PedidoNuevo(
            id: 'n$n',
            numero: 1000 + n,
            clienteId: 'c1',
            creadoPor: 'bodega',
          ),
        );
        await tester.pump();
      }
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Pedido nuevo #1001'), findsNothing);
      expect(find.text('Pedido nuevo #1002'), findsOneWidget);
      expect(find.text('Pedido nuevo #1004'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pump(AvisosPedidosNuevos.duracion);
      await tester.pumpAndSettle();
      expect(find.textContaining('Pedido nuevo'), findsNothing);
    });

    testWidgets('el pedido que registró uno mismo no se avisa', (tester) async {
      final (_, avisos) = await montarConRutas(tester, pedidos: PedidosDoble());

      avisos.emitir(
        const PedidoNuevo(
          id: 'n',
          numero: 1045,
          clienteId: 'c1',
          creadoPor: 'p1',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Pedido nuevo'), findsNothing);
    });
  });
}
