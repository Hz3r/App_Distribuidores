import 'package:app_movil/src/config/rutas.dart';
import 'package:app_movil/src/features/carrito/domain/opciones_pedido.dart';
import 'package:app_movil/src/features/carrito/presentation/carrito_providers.dart';
import 'package:app_movil/src/features/direcciones/data/direcciones_repositorio_supabase.dart';
import 'package:app_movil/src/features/direcciones/domain/direcciones_repositorio.dart';
import 'package:app_movil/src/features/sesion/domain/acceso.dart';
import 'package:app_movil/src/shared/widgets/campo_etiquetado.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../catalogo/montar_cliente.dart';
import '../perfil/fabricas_perfil.dart';
import '../sesion/acceso_fijo.dart';
import '../soporte/dobles_cliente.dart';
import '../soporte/fabricas_cliente.dart';

void main() {
  late DireccionesRepositorioFijo direcciones;
  late ProviderContainer container;
  late GoRouter router;

  setUp(() => direcciones = DireccionesRepositorioFijo());

  Future<void> montar(WidgetTester tester, {String? direccionNegocio}) async {
    final activa = bodegaConDatos(
      direccion: direccionNegocio,
      referencia: direccionNegocio == null ? null : 'Frente al parque',
    );
    final montado = await montarCliente(
      tester,
      repositorio: CatalogoRepositorioVacio(),
      control: ControlAccesoFijo(
        ConAcceso(membresias: [activa], activa: activa),
      ),
      direcciones: direcciones,
      ubicacion: AppRutas.direcciones,
    );
    container = montado.container;
    router = montado.router;
  }

  Finder campo(String etiqueta) => find.descendant(
    of: find.byWidgetPredicate(
      (w) => w is CampoEtiquetado && w.etiqueta == etiqueta,
    ),
    matching: find.byType(TextFormField),
  );

  Future<void> tocar(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> escribir(
    WidgetTester tester,
    String etiqueta,
    String valor,
  ) async {
    await tester.enterText(campo(etiqueta), valor);
    await tester.pump();
  }

  FilledButton botonAgregar(WidgetTester tester) =>
      tester.widget(find.widgetWithText(FilledButton, 'Agregar dirección'));

  testWidgets('muestra la dirección del negocio y las adicionales', (
    tester,
  ) async {
    direcciones.direcciones = [
      direccionDePrueba('dir-1', referencia: 'Portón verde'),
      direccionDePrueba('dir-2', etiqueta: 'Local 2', direccion: 'Av. Perú 9'),
    ];
    await montar(tester, direccionNegocio: 'Av. Los Olivos 123');

    expect(find.text('Direcciones de entrega'), findsOneWidget);
    expect(find.text('Dirección del negocio'), findsOneWidget);
    expect(find.text('Av. Los Olivos 123'), findsOneWidget);
    expect(find.text('Ref.: Frente al parque'), findsOneWidget);
    expect(find.text('Almacén'), findsOneWidget);
    expect(find.text('Jr. Unión 456, Comas'), findsOneWidget);
    expect(find.text('Ref.: Portón verde'), findsOneWidget);
    expect(find.text('Local 2'), findsOneWidget);
    expect(find.text('Av. Perú 9'), findsOneWidget);
    expect(botonAgregar(tester).onPressed, isNotNull);
  });

  testWidgets('sin dirección del negocio lo dice, y "Editar" lleva a Datos '
      'del negocio', (tester) async {
    await montar(tester);

    expect(find.text('Sin dirección registrada'), findsOneWidget);

    await tocar(tester, find.text('Editar'));
    expect(router.state.matchedLocation, AppRutas.datosNegocio);
  });

  testWidgets('agregar: valida, guarda sin espacios sobrantes y la muestra', (
    tester,
  ) async {
    await montar(tester, direccionNegocio: 'Av. Los Olivos 123');

    await tocar(tester, find.text('Agregar dirección'));
    expect(find.text('Nueva dirección'), findsOneWidget);

    await tocar(tester, find.text('Guardar'));
    expect(find.text('Ponle un nombre, por ejemplo "Almacén".'), findsOne);
    expect(find.text('Escribe la dirección.'), findsOneWidget);
    expect(direcciones.bitacora, isEmpty);

    await escribir(tester, 'Nombre', '  Almacén ');
    await escribir(tester, 'Dirección', ' Jr. Unión 456, Comas ');
    await escribir(tester, 'Referencia (opcional)', '  ');
    await tocar(tester, find.text('Guardar'));

    expect(direcciones.bitacora, [
      'crear:  Almacén | Jr. Unión 456, Comas |  ',
    ]);
    expect(find.text('Nueva dirección'), findsNothing);
    expect(find.text('Almacén'), findsOneWidget);
    expect(find.text('Jr. Unión 456, Comas'), findsOneWidget);
    expect(find.text('Dirección agregada'), findsOneWidget);
    await dejarPasarAviso(tester);
  });

  testWidgets('si no se puede guardar, el formulario sigue abierto y avisa', (
    tester,
  ) async {
    direcciones.errorGuardar = Exception('sin red');
    await montar(tester);

    await tocar(tester, find.text('Agregar dirección'));
    await escribir(tester, 'Nombre', 'Almacén');
    await escribir(tester, 'Dirección', 'Jr. Unión 456');
    await tocar(tester, find.text('Guardar'));

    expect(
      find.text('No se pudo guardar la dirección. Inténtalo de nuevo.'),
      findsOneWidget,
    );
    expect(find.text('Nueva dirección'), findsOneWidget);
    expect(
      tester.widget<TextFormField>(campo('Nombre')).controller!.text,
      'Almacén',
    );
  });

  testWidgets('editar cambia la dirección, también en el pedido en curso', (
    tester,
  ) async {
    final almacen = direccionDePrueba('dir-1');
    direcciones.direcciones = [almacen];
    await montar(tester);
    container
        .read(opcionesPedidoActualesProvider.notifier)
        .fijar(OpcionesPedido(direccion: almacen));

    await tocar(tester, find.byTooltip('Opciones de Almacén'));
    // "Editar" también está en la tarjeta del negocio: el del menú va encima.
    await tocar(tester, find.text('Editar').last);
    expect(find.text('Editar dirección'), findsOneWidget);
    await escribir(tester, 'Dirección', 'Jr. Unión 999');
    await tocar(tester, find.text('Guardar'));

    expect(direcciones.bitacora, ['actualizar:dir-1|Almacén|Jr. Unión 999|']);
    expect(find.text('Jr. Unión 999'), findsOneWidget);
    expect(
      container.read(opcionesPedidoActualesProvider).direccion?.direccion,
      'Jr. Unión 999',
    );
    expect(find.text('Dirección guardada'), findsOneWidget);
    await dejarPasarAviso(tester);
  });

  testWidgets('eliminar pide confirmación, la quita y la saca del pedido en '
      'curso', (tester) async {
    final almacen = direccionDePrueba('dir-1');
    direcciones.direcciones = [almacen];
    await montar(tester);
    container
        .read(opcionesPedidoActualesProvider.notifier)
        .fijar(OpcionesPedido(direccion: almacen));

    await tocar(tester, find.byTooltip('Opciones de Almacén'));
    await tocar(tester, find.text('Eliminar'));
    expect(find.text('¿Eliminar "Almacén"?'), findsOneWidget);
    await tocar(tester, find.text('Cancelar'));
    expect(direcciones.bitacora, isEmpty);
    expect(find.text('Almacén'), findsOneWidget);

    await tocar(tester, find.byTooltip('Opciones de Almacén'));
    await tocar(tester, find.text('Eliminar'));
    await tocar(tester, find.widgetWithText(TextButton, 'Eliminar'));

    expect(direcciones.bitacora, ['eliminar:dir-1']);
    expect(find.text('Almacén'), findsNothing);
    expect(container.read(opcionesPedidoActualesProvider).direccion, isNull);
    expect(find.text('Dirección eliminada'), findsOneWidget);
    await dejarPasarAviso(tester);
  });

  testWidgets('con $maximoDirecciones direcciones no deja agregar más', (
    tester,
  ) async {
    direcciones.direcciones = [
      for (var i = 1; i <= maximoDirecciones; i++)
        direccionDePrueba('dir-$i', etiqueta: 'Local $i'),
    ];
    await montar(tester);

    expect(botonAgregar(tester).onPressed, isNull);
    final aviso = find.textContaining(
      'Llegaste al máximo de $maximoDirecciones',
    );
    await tester.scrollUntilVisible(
      aviso,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(aviso, findsOneWidget);
  });

  testWidgets('si no cargan, "Reintentar" las vuelve a leer', (tester) async {
    direcciones.errorListar = Exception('sin red');
    await montar(tester);

    expect(find.text('No pudimos cargar tus direcciones.'), findsOneWidget);
    expect(find.text('Agregar dirección'), findsNothing);

    direcciones
      ..errorListar = null
      ..direcciones = [direccionDePrueba('dir-1')];
    await tocar(tester, find.text('Reintentar'));

    expect(find.text('Almacén'), findsOneWidget);
  });

  testWidgets('"Volver" regresa al perfil', (tester) async {
    await montar(tester);

    await tocar(tester, find.byTooltip('Volver'));

    expect(router.state.matchedLocation, AppRutas.perfil);
  });

  group('validaciones y columnas', () {
    test('la etiqueta y la dirección no pueden estar vacías ni pasarse', () {
      expect(validarEtiqueta('  '), isNotNull);
      expect(validarEtiqueta('Almacén'), isNull);
      expect(validarEtiqueta('x' * (largoMaximoEtiqueta + 1)), isNotNull);
      expect(validarDireccion(''), isNotNull);
      expect(validarDireccion('Jr. Unión 456'), isNull);
      expect(validarDireccion('x' * (largoMaximoDireccion + 1)), isNotNull);
    });

    test(
      'se guardan sin espacios sobrantes y la referencia vacía como null',
      () {
        expect(
          camposDireccion(
            etiqueta: ' Almacén ',
            direccion: ' Jr. Unión 456 ',
            referencia: '   ',
          ),
          {
            'etiqueta': 'Almacén',
            'direccion': 'Jr. Unión 456',
            'referencia': null,
          },
        );
        expect(
          camposDireccion(
            etiqueta: 'Almacén',
            direccion: 'Jr. Unión 456',
            referencia: ' Portón verde ',
          )['referencia'],
          'Portón verde',
        );
      },
    );
  });
}
