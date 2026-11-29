import 'package:app_movil/src/config/rutas.dart';
import 'package:app_movil/src/features/carrito/presentation/carrito_providers.dart';
import 'package:app_movil/src/features/carrito/presentation/carrito_screen.dart';
import 'package:app_movil/src/features/catalogo/domain/catalogo.dart';
import 'package:app_movil/src/features/sesion/domain/acceso.dart';
import 'package:core/core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../catalogo/fabricas.dart';
import '../catalogo/montar_cliente.dart';
import '../registro/dobles.dart';
import '../soporte/dobles_cliente.dart';

/// Catálogo de la prueba: "Cerveza Rubia" (caja de S/ 62.90, stock 340),
/// "Cerveza Negra" (caja de S/ 45.00, stock 120) y "Ron" con solo 5.
Catalogo catalogoDelCarrito() => Catalogo(
  distribuidorId: 'd1',
  clienteNegocioId: 'cn-d1',
  categorias: [categoria('c1')],
  productos: [
    producto(
      'p1',
      nombre: 'Cerveza Rubia 630 ml',
      stockFisico: 340 * 12,
      presentaciones: [
        presentacion(
          'p1-caja',
          productoId: 'p1',
          nombre: 'Caja x 12',
          factor: 12,
          precioBase: 6290,
        ),
      ],
    ),
    producto(
      'p2',
      nombre: 'Cerveza Negra 330 ml',
      presentaciones: [
        presentacion(
          'p2-caja',
          productoId: 'p2',
          nombre: 'Caja x 24',
          precioBase: 4500,
        ),
      ],
    ),
    producto(
      'p3',
      nombre: 'Ron Añejo 750 ml',
      stockFisico: 5,
      presentaciones: [
        presentacion(
          'p3-bot',
          productoId: 'p3',
          nombre: 'Botella',
          precioBase: 3990,
        ),
      ],
    ),
  ],
  preciosLista: const {},
);

/// Acceso de una bodega con los datos pedidos.
ControlAccesoFalso accesoDe({
  String? direccion = 'Av. Los Olivos 123, Comas',
  bool credito = false,
  int? limite,
}) {
  final base = bodegaDePrueba();
  final bodega = base.copyWith(
    clienteNegocio: base.clienteNegocio!.copyWith(
      direccion: direccion,
      creditoHabilitado: credito,
      limiteCreditoCentimos: limite,
    ),
  );
  return ControlAccesoFalso(ConAcceso(membresias: [bodega], activa: bodega));
}

void main() {
  late ProviderContainer container;

  /// Monta el carrito con [lineas] (presentación → cantidad) ya dentro.
  Future<void> montar(
    WidgetTester tester, {
    Map<String, int> lineas = const {},
    ControlAccesoFalso? control,
    CreditoRepositorioFijo? credito,
    String ubicacion = AppRutas.carrito,
  }) async {
    final montado = await montarCliente(
      tester,
      repositorio: CatalogoRepositorioFijo(catalogoDelCarrito()),
      control: control ?? accesoDe(),
      credito: credito,
      ubicacion: AppRutas.catalogo,
    );
    container = montado.container;
    lineas.forEach((id, n) {
      container
          .read(carritoActualProvider.notifier)
          .agregar(id, n, disponible: 1000);
    });
    montado.router.go(ubicacion);
    await tester.pumpAndSettle();
  }

  Finder linea(String presentacionId) =>
      find.byKey(ValueKey('linea-$presentacionId'));

  Finder enLinea(String presentacionId, Finder buscado) =>
      find.descendant(of: linea(presentacionId), matching: buscado);

  int cantidadDe(String id) =>
      container.read(carritoActualProvider).cantidadDe(id);

  FilledButton botonConfirmar(WidgetTester tester) =>
      tester.widget(find.widgetWithText(FilledButton, 'Confirmar pedido'));

  Future<void> tocar(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('carrito vacío: mensaje y botón al catálogo', (tester) async {
    await montar(tester);

    expect(find.text('Tu carrito está vacío'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Ir al catálogo'), findsOne);
    expect(find.text('Confirmar pedido'), findsNothing);

    await tester.tap(find.text('Ir al catálogo'));
    await tester.pumpAndSettle();
    expect(find.text('Catálogo'), findsWidgets);
    expect(find.text('Tu carrito está vacío'), findsNothing);
  });

  testWidgets('con dos líneas: nombres, subtotal y total', (tester) async {
    await montar(tester, lineas: {'p1-caja': 1, 'p2-caja': 2});

    expect(find.text('Cerveza Rubia 630 ml'), findsOneWidget);
    expect(find.text('Cerveza Negra 330 ml'), findsOneWidget);
    expect(find.text('Subtotal (3 productos)'), findsOneWidget);
    // 62.90 + 2 × 45.00 = 152.90, en el subtotal y en el total.
    expect(find.text('S/ 152.90'), findsNWidgets(2));
    expect(find.text('Total'), findsOneWidget);
  });

  testWidgets('una sola unidad dice "producto" en singular', (tester) async {
    await montar(tester, lineas: {'p2-caja': 1});

    expect(find.text('Subtotal (1 producto)'), findsOneWidget);
  });

  testWidgets('(+) sube la cantidad y el total', (tester) async {
    await montar(tester, lineas: {'p2-caja': 1});

    await tester.tap(enLinea('p2-caja', find.byTooltip('Sumar uno')));
    await tester.pumpAndSettle();

    expect(cantidadDe('p2-caja'), 2);
    expect(find.text('Subtotal (2 productos)'), findsOneWidget);
    expect(find.text('S/ 90.00'), findsNWidgets(3)); // línea, subtotal, total
  });

  testWidgets('(+) se deshabilita al llegar a lo disponible', (tester) async {
    await montar(tester, lineas: {'p3-bot': 4});
    final mas = enLinea('p3-bot', find.byTooltip('Sumar uno'));

    await tester.tap(mas);
    await tester.pumpAndSettle();

    expect(cantidadDe('p3-bot'), 5);
    expect(
      tester
          .widget<IconButton>(
            enLinea('p3-bot', find.widgetWithIcon(IconButton, Icons.add)),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets('(−) en 1 quita la línea', (tester) async {
    await montar(tester, lineas: {'p1-caja': 1, 'p2-caja': 2});

    await tester.tap(enLinea('p1-caja', find.byTooltip('Restar uno')));
    await tester.pumpAndSettle();

    expect(cantidadDe('p1-caja'), 0);
    expect(linea('p1-caja'), findsNothing);
    expect(linea('p2-caja'), findsOneWidget);

    await tester.tap(enLinea('p2-caja', find.byTooltip('Restar uno')));
    await tester.pumpAndSettle();
    expect(cantidadDe('p2-caja'), 1);
  });

  testWidgets('"Vaciar" pide confirmación y vacía solo al aceptar', (
    tester,
  ) async {
    await montar(tester, lineas: {'p1-caja': 1});

    await tester.tap(find.text('Vaciar'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(cantidadDe('p1-caja'), 1);
    expect(find.byType(AlertDialog), findsNothing);

    await tester.tap(find.text('Vaciar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vaciar carrito'));
    await tester.pumpAndSettle();
    expect(container.read(carritoActualProvider).lineas, 0);
    expect(find.text('Tu carrito está vacío'), findsOneWidget);
  });

  testWidgets('excede el stock: "Solo quedan N", "Ajustar a N" y confirmar '
      'bloqueado con el motivo', (tester) async {
    await montar(tester, lineas: {'p3-bot': 8});

    expect(find.text('Solo quedan 5'), findsOneWidget);
    expect(find.text('Ajustar a 5'), findsOneWidget);
    expect(botonConfirmar(tester).onPressed, isNull);
    expect(
      find.text('Corrige los productos marcados para continuar.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Ajustar a 5'));
    await tester.pumpAndSettle();

    expect(cantidadDe('p3-bot'), 5);
    expect(find.text('Solo quedan 5'), findsNothing);
    expect(botonConfirmar(tester).onPressed, isNotNull);
  });

  testWidgets('presentación que ya no está: "Ya no está disponible" y '
      '"Quitar"', (tester) async {
    await montar(tester, lineas: {'p2-caja': 1, 'fantasma': 2});

    expect(find.text('Ya no está disponible'), findsOneWidget);
    expect(botonConfirmar(tester).onPressed, isNull);
    expect(find.text('Subtotal (1 producto)'), findsOneWidget);

    await tester.tap(find.text('Quitar'));
    await tester.pumpAndSettle();

    expect(cantidadDe('fantasma'), 0);
    expect(find.text('Ya no está disponible'), findsNothing);
    expect(botonConfirmar(tester).onPressed, isNotNull);
  });

  testWidgets('sin crédito habilitado no existe la opción "Crédito"', (
    tester,
  ) async {
    await montar(tester, lineas: {'p2-caja': 1});

    expect(find.text('Contado'), findsOneWidget);
    expect(find.text('Crédito'), findsNothing);
    expect(find.textContaining('Disponible S/'), findsNothing);
  });

  testWidgets('con crédito habilitado muestra el disponible', (tester) async {
    final credito = CreditoRepositorioFijo(18000);
    await montar(
      tester,
      lineas: {'p2-caja': 1},
      control: accesoDe(credito: true, limite: 50000),
      credito: credito,
    );

    expect(find.text('Crédito'), findsOneWidget);
    expect(find.text('Disponible S/ 320.00'), findsOneWidget);
    expect(credito.lecturas, [(distribuidorId: 'd1', clienteId: 'cn-d1')]);
  });

  testWidgets('crédito: el total que supera lo disponible bloquea confirmar', (
    tester,
  ) async {
    await montar(
      tester,
      lineas: {'p1-caja': 1},
      control: accesoDe(credito: true, limite: 5000),
    );

    await tocar(tester, find.text('Crédito'));

    expect(find.text('El total supera tu crédito disponible.'), findsOne);
    expect(botonConfirmar(tester).onPressed, isNull);

    await tocar(tester, find.text('Contado'));
    expect(botonConfirmar(tester).onPressed, isNotNull);
  });

  testWidgets('crédito sin poder consultar la deuda bloquea y deja '
      'reintentar', (tester) async {
    final credito = CreditoRepositorioFijo()..error = Exception('sin red');
    await montar(
      tester,
      lineas: {'p2-caja': 1},
      control: accesoDe(credito: true, limite: 50000),
      credito: credito,
    );

    await tocar(tester, find.text('Crédito'));

    expect(
      find.text('No pudimos consultar tu crédito. Inténtalo de nuevo.'),
      findsOneWidget,
    );
    expect(botonConfirmar(tester).onPressed, isNull);

    credito
      ..error = null
      ..deudaCentimos = 0;
    await tocar(tester, find.text('Reintentar'));
    expect(find.text('Disponible S/ 500.00'), findsOneWidget);
    expect(botonConfirmar(tester).onPressed, isNotNull);
  });

  testWidgets('reparto muestra la dirección y "Recojo" la oculta', (
    tester,
  ) async {
    await montar(tester, lineas: {'p2-caja': 1});

    expect(find.text('Av. Los Olivos 123, Comas'), findsOneWidget);
    expect(find.text('Cambiar'), findsOneWidget);

    await tocar(tester, find.text('Recojo'));

    expect(find.text('Av. Los Olivos 123, Comas'), findsNothing);
    expect(find.text('Cambiar'), findsNothing);
  });

  testWidgets('reparto sin dirección: muestra el motivo y deshabilita; '
      '"Recojo" habilita', (tester) async {
    await montar(
      tester,
      lineas: {'p2-caja': 1},
      control: accesoDe(direccion: null),
    );

    expect(
      find.text('Agrega la dirección de tu negocio para pedir con reparto.'),
      findsOneWidget,
    );
    expect(botonConfirmar(tester).onPressed, isNull);

    await tocar(tester, find.text('Recojo'));

    expect(
      find.text('Agrega la dirección de tu negocio para pedir con reparto.'),
      findsNothing,
    );
    expect(botonConfirmar(tester).onPressed, isNotNull);
  });

  testWidgets('"Cambiar" lleva a Perfil', (tester) async {
    final montado = await montarCliente(
      tester,
      repositorio: CatalogoRepositorioFijo(catalogoDelCarrito()),
      control: accesoDe(),
      ubicacion: AppRutas.carrito,
    );
    container = montado.container;
    container
        .read(carritoActualProvider.notifier)
        .agregar('p2-caja', 1, disponible: 100);
    await tester.pumpAndSettle();

    await tocar(tester, find.text('Cambiar'));

    expect(montado.router.state.matchedLocation, AppRutas.perfil);
  });

  testWidgets('el método de pago y la nota quedan en las opciones', (
    tester,
  ) async {
    await montar(tester, lineas: {'p2-caja': 1});

    await tocar(tester, find.text('Yape/Plin'));
    await tester.enterText(find.byType(TextField), 'Dejar en la puerta');
    await tester.pumpAndSettle();

    final opciones = container.read(opcionesPedidoActualesProvider);
    expect(opciones.metodo, MetodoPago.billeteraDigital);
    expect(opciones.nota, 'Dejar en la puerta');
  });

  testWidgets('la nota no pasa de $largoMaximoNotaEsperado caracteres', (
    tester,
  ) async {
    await montar(tester, lineas: {'p2-caja': 1});

    await tester.enterText(find.byType(TextField), 'a' * 400);
    await tester.pumpAndSettle();

    expect(
      container.read(opcionesPedidoActualesProvider).nota.length,
      largoMaximoNotaEsperado,
    );
  });

  testWidgets('con el carrito bloqueado los controles están deshabilitados', (
    tester,
  ) async {
    await montar(tester, lineas: {'p3-bot': 8, 'p2-caja': 2});
    container.read(carritoBloqueadoProvider.notifier).fijar(true);
    await tester.pumpAndSettle();

    for (final icono in [Icons.add, Icons.remove]) {
      final botones = find.widgetWithIcon(IconButton, icono);
      expect(botones, findsNWidgets(2));
      for (final boton in tester.widgetList<IconButton>(botones)) {
        expect(boton.onPressed, isNull, reason: '$icono');
      }
    }
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'Ajustar a 5'))
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'Vaciar'))
          .onPressed,
      isNull,
    );
    expect(botonConfirmar(tester).onPressed, isNull);
  });

  testWidgets('el carrito abierto desde el detalle usa la misma pantalla', (
    tester,
  ) async {
    await montar(
      tester,
      lineas: {'p2-caja': 1},
      ubicacion: AppRutas.carritoDesdeDetalle('p2'),
    );

    expect(find.byType(CarritoScreen), findsOneWidget);
    expect(find.text('Cerveza Negra 330 ml'), findsOneWidget);
  });
}

const largoMaximoNotaEsperado = 300;
