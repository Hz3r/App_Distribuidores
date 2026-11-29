import 'dart:async';

import 'package:app_movil/src/config/rutas.dart';
import 'package:app_movil/src/features/sesion/domain/acceso.dart';
import 'package:app_movil/src/shared/widgets/campo_etiquetado.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../catalogo/montar_cliente.dart';
import '../sesion/acceso_fijo.dart';
import '../soporte/dobles_cliente.dart';
import 'fabricas_perfil.dart';

const _mensajeVacio = 'Este dato no se puede dejar vacío.';
const _mensajeError = 'No se pudieron guardar los datos. Inténtalo de nuevo.';

void main() {
  late PerfilRepositorioFijo perfil;
  late ControlAccesoFijo control;

  setUp(() {
    perfil = PerfilRepositorioFijo(perfil: perfilDePrueba());
  });

  /// La bodega con todos sus datos, salvo [documento].
  Membresia bodega({String? documento}) => bodegaConDatos(
    telefono: '987654321',
    direccion: 'Av. Los Olivos 123',
    referencia: 'Frente al parque',
    documento: documento,
  );

  Future<({dynamic router, dynamic container})> montar(
    WidgetTester tester, {
    Membresia? membresia,
    String ubicacion = AppRutas.datosNegocio,
  }) {
    final activa = membresia ?? bodega(documento: '20601234567');
    control = ControlAccesoFijo(
      ConAcceso(membresias: [activa], activa: activa),
    );
    return montarCliente(
      tester,
      repositorio: CatalogoRepositorioVacio(),
      perfil: perfil,
      control: control,
      ubicacion: ubicacion,
    );
  }

  Finder campo(String etiqueta) => find.descendant(
    of: find.byWidgetPredicate(
      (w) => w is CampoEtiquetado && w.etiqueta == etiqueta,
    ),
    matching: find.byType(TextFormField),
  );

  String texto(WidgetTester tester, String etiqueta) =>
      tester.widget<TextFormField>(campo(etiqueta)).controller!.text;

  Future<void> escribir(
    WidgetTester tester,
    String etiqueta,
    String valor,
  ) async {
    await tester.ensureVisible(campo(etiqueta));
    await tester.pump();
    await tester.enterText(campo(etiqueta), valor);
    await tester.pump();
  }

  Future<void> guardar(WidgetTester tester) async {
    final boton = find.text('Guardar');
    await tester.ensureVisible(boton);
    await tester.pump();
    await tester.tap(boton);
    await tester.pumpAndSettle();
  }

  group('formulario', () {
    testWidgets('muestra los datos actuales de la bodega y de la '
        'persona', (tester) async {
      await montar(tester);

      expect(find.text('Datos del negocio'), findsOneWidget);
      expect(texto(tester, 'Nombre del negocio'), 'Bodega Don Pepe');
      expect(find.text('Lo cambia tu distribuidor'), findsOneWidget);
      expect(texto(tester, 'RUC o DNI'), '20601234567');
      expect(texto(tester, 'Dirección de entrega'), 'Av. Los Olivos 123');
      expect(texto(tester, 'Referencia'), 'Frente al parque');
      expect(texto(tester, 'Teléfono'), '987654321');
      expect(texto(tester, 'Tu nombre'), 'José Ramírez');
    });

    testWidgets('el nombre del negocio y un RUC con valor no se pueden '
        'editar', (tester) async {
      await montar(tester);

      bool soloLectura(String etiqueta) => tester
          .widget<TextField>(
            find.descendant(
              of: campo(etiqueta),
              matching: find.byType(TextField),
            ),
          )
          .readOnly;
      expect(soloLectura('Nombre del negocio'), isTrue);
      expect(soloLectura('RUC o DNI'), isTrue);
      expect(soloLectura('Dirección de entrega'), isFalse);
    });

    testWidgets('un RUC vacío se puede completar', (tester) async {
      await montar(tester, membresia: bodega());

      await escribir(tester, 'RUC o DNI', '20601234567');
      await guardar(tester);

      expect(perfil.llamadasCompletar.single.documento, '20601234567');
    });

    testWidgets('un RUC que no es DNI ni RUC no se guarda', (tester) async {
      await montar(tester, membresia: bodega());

      await escribir(tester, 'RUC o DNI', '123');
      await guardar(tester);

      expect(
        find.text('Debe ser un DNI (8 dígitos) o un RUC (11 dígitos).'),
        findsOneWidget,
      );
      expect(perfil.llamadasCompletar, isEmpty);
    });

    testWidgets('un teléfono que no es un celular no se guarda', (
      tester,
    ) async {
      await montar(tester);

      await escribir(tester, 'Teléfono', '12345');
      await guardar(tester);

      expect(find.text('Escribe un celular de 9 dígitos.'), findsOneWidget);
      expect(perfil.llamadasCompletar, isEmpty);
    });

    testWidgets('un teléfono que no cambió no se valida', (tester) async {
      // Un dato antiguo que no cumple el formato no bloquea otros cambios.
      await montar(
        tester,
        membresia: bodegaConDatos(
          telefono: '12345',
          direccion: 'Av. Los Olivos 123',
          referencia: 'Frente al parque',
          documento: '20601234567',
        ),
      );

      await escribir(tester, 'Dirección de entrega', 'Jr. Lima 456');
      await guardar(tester);

      expect(find.text('Escribe un celular de 9 dígitos.'), findsNothing);
      expect(perfil.llamadasCompletar.single.direccion, 'Jr. Lima 456');
      await dejarPasarAviso(tester);
    });

    testWidgets('los campos tienen su largo máximo', (tester) async {
      await montar(tester);

      await escribir(tester, 'Dirección de entrega', 'a' * 250);
      await escribir(tester, 'Referencia', 'b' * 250);
      await escribir(tester, 'Teléfono', '9' * 30);
      await escribir(tester, 'Tu nombre', 'c' * 120);

      expect(texto(tester, 'Dirección de entrega'), hasLength(200));
      expect(texto(tester, 'Referencia'), hasLength(200));
      expect(texto(tester, 'Teléfono'), hasLength(20));
      expect(texto(tester, 'Tu nombre'), hasLength(80));
    });

    testWidgets('si no carga el perfil, ofrece reintentar', (tester) async {
      perfil.errorPerfil = Exception('sin red');
      await montar(tester);

      expect(find.text('No pudimos cargar tus datos.'), findsOneWidget);
      expect(find.text('Guardar'), findsNothing);

      perfil.errorPerfil = null;
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();

      expect(texto(tester, 'Tu nombre'), 'José Ramírez');
    });
  });

  group('validación', () {
    for (final (etiqueta, valorInicial) in [
      ('Dirección de entrega', 'Av. Los Olivos 123'),
      ('Referencia', 'Frente al parque'),
      ('Teléfono', '987654321'),
    ]) {
      testWidgets('vaciar "$etiqueta" ($valorInicial) da error y no '
          'guarda', (tester) async {
        await montar(tester);

        await escribir(tester, etiqueta, '   ');
        await guardar(tester);

        expect(find.text(_mensajeVacio), findsOneWidget);
        expect(perfil.llamadasCompletar, isEmpty);
        expect(perfil.nombresGuardados, isEmpty);
        expect(control.refrescos, 0);
      });
    }

    testWidgets('un campo que estaba vacío puede seguir vacío', (tester) async {
      await montar(
        tester,
        membresia: bodegaConDatos(telefono: null, documento: '20601234567'),
      );

      await escribir(tester, 'Dirección de entrega', 'Av. Nueva 1');
      await guardar(tester);

      expect(find.text(_mensajeVacio), findsNothing);
      expect(perfil.llamadasCompletar.single.direccion, 'Av. Nueva 1');
    });

    testWidgets('"Tu nombre" es obligatorio', (tester) async {
      await montar(tester);

      await escribir(tester, 'Tu nombre', '');
      await guardar(tester);

      expect(find.text('Escribe tu nombre.'), findsOneWidget);
      expect(perfil.nombresGuardados, isEmpty);
    });
  });

  group('guardar', () {
    testWidgets('solo envía lo que cambió, refresca y vuelve con el '
        'aviso', (tester) async {
      final montado = await montar(tester);
      final lecturasPerfil = perfil.lecturasPerfil;

      await escribir(tester, 'Dirección de entrega', '  Jr. Lima 456  ');
      await guardar(tester);

      final llamada = perfil.llamadasCompletar.single;
      expect(llamada.distribuidorId, 'd1');
      expect(llamada.direccion, 'Jr. Lima 456');
      expect(llamada.documento, isNull);
      expect(llamada.referencia, isNull);
      expect(llamada.telefono, isNull);
      expect(perfil.nombresGuardados, isEmpty);
      expect(control.refrescos, 1);
      expect(perfil.lecturasPerfil, greaterThan(lecturasPerfil));
      expect(find.text('Datos guardados'), findsOneWidget);
      expect(montado.router.state.matchedLocation, AppRutas.perfil);
      await dejarPasarAviso(tester);
    });

    testWidgets('solo el nombre: no llama a completar datos', (tester) async {
      await montar(tester);

      await escribir(tester, 'Tu nombre', 'José R. Ramírez');
      await guardar(tester);

      expect(perfil.nombresGuardados, ['José R. Ramírez']);
      expect(perfil.llamadasCompletar, isEmpty);
      expect(control.refrescos, 1);
      await dejarPasarAviso(tester);
    });

    testWidgets('con varios cambios: completa los datos, guarda el nombre '
        'y después refresca', (tester) async {
      await montar(tester);

      await escribir(tester, 'Referencia', 'Al lado de la farmacia');
      await escribir(tester, 'Teléfono', '999111222');
      await escribir(tester, 'Tu nombre', 'Pepe');
      await guardar(tester);

      final llamada = perfil.llamadasCompletar.single;
      expect(llamada.referencia, 'Al lado de la farmacia');
      expect(llamada.telefono, '999111222');
      expect(llamada.direccion, isNull);
      expect(perfil.bitacora, ['completarDatos', 'guardarNombre']);
      expect(perfil.nombresGuardados, ['Pepe']);
      expect(control.refrescos, 1);
      await dejarPasarAviso(tester);
    });

    testWidgets('sin cambios, vuelve sin llamar a nada', (tester) async {
      final montado = await montar(tester);

      await escribir(tester, 'Dirección de entrega', ' Av. Los Olivos 123 ');
      await guardar(tester);

      expect(perfil.bitacora, isEmpty);
      expect(control.refrescos, 0);
      expect(montado.router.state.matchedLocation, AppRutas.perfil);
    });

    testWidgets('si falla, se queda en la pantalla con el mensaje', (
      tester,
    ) async {
      perfil.errorCompletar = Exception('sin red');
      final montado = await montar(tester);

      await escribir(tester, 'Dirección de entrega', 'Jr. Lima 456');
      await guardar(tester);

      expect(find.text(_mensajeError), findsOneWidget);
      expect(montado.router.state.matchedLocation, AppRutas.datosNegocio);
      expect(control.refrescos, 0);
      expect(texto(tester, 'Dirección de entrega'), 'Jr. Lima 456');
      await dejarPasarAviso(tester);

      // El botón vuelve a estar disponible: el reintento funciona.
      perfil.errorCompletar = null;
      await guardar(tester);
      expect(perfil.llamadasCompletar, hasLength(2));
      expect(montado.router.state.matchedLocation, AppRutas.perfil);
      await dejarPasarAviso(tester);
    });

    testWidgets('si falla guardar el nombre, también avisa y no sale', (
      tester,
    ) async {
      perfil.errorGuardarNombre = Exception('sin permiso');
      final montado = await montar(tester);

      await escribir(tester, 'Tu nombre', 'Pepe');
      await guardar(tester);

      expect(find.text(_mensajeError), findsOneWidget);
      expect(montado.router.state.matchedLocation, AppRutas.datosNegocio);
      expect(control.refrescos, 0);
      await dejarPasarAviso(tester);
    });

    testWidgets('si los datos se guardaron y falla guardar el nombre, igual '
        'refresca el acceso y avisa el error', (tester) async {
      perfil.errorGuardarNombre = Exception('sin permiso');
      final montado = await montar(tester);

      await escribir(tester, 'Dirección de entrega', 'Jr. Lima 456');
      await escribir(tester, 'Tu nombre', 'Pepe');
      await guardar(tester);

      expect(perfil.llamadasCompletar, hasLength(1));
      expect(control.refrescos, 1);
      expect(find.text(_mensajeError), findsOneWidget);
      expect(montado.router.state.matchedLocation, AppRutas.datosNegocio);
      await dejarPasarAviso(tester);
    });

    testWidgets('si los datos se guardaron pero no se pudo refrescar el '
        'acceso, igual vuelve con el aviso', (tester) async {
      control = ControlAccesoFijo(
        ConAcceso(
          membresias: [bodega(documento: '20601234567')],
          activa: bodega(documento: '20601234567'),
        ),
      );
      final montado = await montarCliente(
        tester,
        repositorio: CatalogoRepositorioVacio(),
        perfil: perfil,
        control: control..errorAlRefrescar = Exception('sin red'),
        ubicacion: AppRutas.datosNegocio,
      );

      await escribir(tester, 'Dirección de entrega', 'Jr. Lima 456');
      await guardar(tester);

      expect(perfil.llamadasCompletar, hasLength(1));
      expect(find.text('Datos guardados'), findsOneWidget);
      expect(montado.router.state.matchedLocation, AppRutas.perfil);
      await dejarPasarAviso(tester);
    });

    testWidgets('un segundo toque mientras guarda no repite la '
        'llamada', (tester) async {
      perfil.respuestaGuardar = Completer<void>();
      await montar(tester);

      await escribir(tester, 'Dirección de entrega', 'Jr. Lima 456');
      final boton = find.text('Guardar');
      await tester.ensureVisible(boton);
      await tester.pump();
      await tester.tap(boton);
      await tester.pump();
      await tester.tap(find.byType(FilledButton), warnIfMissed: false);
      await tester.pump();

      expect(perfil.llamadasCompletar, hasLength(1));

      perfil.respuestaGuardar!.complete();
      await tester.pumpAndSettle();
      expect(perfil.llamadasCompletar, hasLength(1));
      await dejarPasarAviso(tester);
    });
  });

  group('volver al carrito', () {
    final desdeCarrito = '${AppRutas.datosNegocio}?volver=carrito';

    testWidgets('al guardar con éxito vuelve al carrito', (tester) async {
      final montado = await montar(tester, ubicacion: desdeCarrito);

      await escribir(tester, 'Dirección de entrega', 'Jr. Lima 456');
      await guardar(tester);

      expect(montado.router.state.matchedLocation, AppRutas.carrito);
      await dejarPasarAviso(tester);
    });

    testWidgets('sin cambios también vuelve al carrito', (tester) async {
      final montado = await montar(tester, ubicacion: desdeCarrito);

      await guardar(tester);

      expect(montado.router.state.matchedLocation, AppRutas.carrito);
    });

    testWidgets('el botón atrás vuelve al carrito', (tester) async {
      final montado = await montar(tester, ubicacion: desdeCarrito);

      await tester.tap(find.byTooltip('Volver'));
      await tester.pumpAndSettle();

      expect(montado.router.state.matchedLocation, AppRutas.carrito);
    });

    testWidgets('cualquier otro valor se ignora y vuelve al perfil', (
      tester,
    ) async {
      final montado = await montar(
        tester,
        ubicacion: '${AppRutas.datosNegocio}?volver=inicio',
      );

      await tester.tap(find.byTooltip('Volver'));
      await tester.pumpAndSettle();

      expect(montado.router.state.matchedLocation, AppRutas.perfil);
    });

    testWidgets('sin el parámetro, atrás y guardar van al perfil', (
      tester,
    ) async {
      final montado = await montar(tester);

      await tester.tap(find.byTooltip('Volver'));
      await tester.pumpAndSettle();

      expect(montado.router.state.matchedLocation, AppRutas.perfil);
    });
  });
}
