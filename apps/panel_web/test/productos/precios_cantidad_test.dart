import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:panel_web/src/features/productos/domain/catalogo_repositorio.dart';
import 'package:panel_web/src/features/productos/domain/guardar_producto.dart';
import 'package:panel_web/src/features/productos/domain/precios_cantidad.dart';
import 'package:panel_web/src/features/productos/presentation/productos_screen.dart';

import '../soporte/dobles.dart';
import '../soporte/montar.dart';

PrecioVolumen tramo(String id, int desde, int precio) => PrecioVolumen(
  id: id,
  distribuidorId: 'd1',
  presentacionId: 'caja',
  cantidadMinima: desde,
  precioCentimos: precio,
  creadoEn: DateTime.utc(2026),
);

CatalogoDoble catalogoDemo({List<PrecioVolumen> tramos = const []}) =>
    CatalogoDoble(
      categorias: [categoria('c1', 'Cervezas')],
      productos: [
        producto(
          'p1',
          nombre: 'Cerveza Lager',
          categoriaId: 'c1',
          presentaciones: [
            presentacion(
              'caja',
              nombre: 'Caja x12',
              factor: 12,
              precio: 5000,
            ).copyWith(preciosVolumen: tramos),
          ],
        ),
      ],
    );

Future<void> tocar(WidgetTester tester, Finder boton) async {
  await tester.ensureVisible(boton);
  await tester.pumpAndSettle();
  await tester.tap(boton);
  await tester.pumpAndSettle();
}

Finder campo(String etiqueta) => find.widgetWithText(TextFormField, etiqueta);

void main() {
  group('revisarTramos', () {
    List<ErroresTramo> revisar(
      List<({int? cantidad, int? precio})> tramos, {
      int? base = 5000,
    }) => revisarTramos(tramos, precioBase: base);

    test('tramos bien armados no tienen errores', () {
      final errores = revisar([
        (cantidad: 10, precio: 4500),
        (cantidad: 50, precio: 4200),
      ]);
      expect(
        errores.every((e) => e.cantidad == null && e.precio == null),
        isTrue,
      );
    });

    test('pide cantidad desde 2 y precio escrito', () {
      final errores = revisar([
        (cantidad: null, precio: null),
        (cantidad: 1, precio: 4000),
      ]);
      expect(errores[0].cantidad, 'Escribe una cantidad.');
      expect(errores[0].precio, 'Ej.: 45.00');
      expect(errores[1].cantidad, 'Desde 2 en adelante.');
    });

    test('no deja dos tramos desde la misma cantidad', () {
      final errores = revisar([
        (cantidad: 10, precio: 4500),
        (cantidad: 10, precio: 4400),
      ]);
      expect(errores[0].cantidad, isNull);
      expect(errores[1].cantidad, 'Ya hay un precio desde 10.');
    });

    test('el precio debe ser menor que el normal y bajar con la cantidad', () {
      final errores = revisar([
        (cantidad: 10, precio: 5000),
        (cantidad: 20, precio: 4000),
        (cantidad: 50, precio: 4100),
      ]);
      expect(errores[0].precio, 'Debe ser menor que el normal.');
      expect(errores[1].precio, isNull);
      expect(errores[2].precio, 'Más cantidad, menor precio.');
    });

    test('ahorroPorcentual', () {
      expect(ahorroPorcentual(5000, 4500), 10);
      expect(ahorroPorcentual(5000, 5000), isNull);
      expect(ahorroPorcentual(null, 4500), isNull);
    });
  });

  group('sincronizarTramos', () {
    Future<List<String>> sincronizar(
      List<PrecioVolumen> anteriores,
      List<DatosTramo> nuevos,
    ) async {
      final catalogo = CatalogoDoble();
      await sincronizarTramos(
        catalogo,
        distribuidorId: 'd1',
        presentacionId: 'caja',
        anteriores: anteriores,
        nuevos: nuevos,
      );
      return catalogo.llamadas;
    }

    test('sin cambios no hace nada', () async {
      expect(
        await sincronizar(
          [tramo('t1', 10, 4500)],
          const [
            DatosTramo(id: 't1', cantidadMinima: 10, precioCentimos: 4500),
          ],
        ),
        isEmpty,
      );
    });

    test('borra, luego actualiza y al final crea', () async {
      final llamadas = await sincronizar(
        [tramo('t1', 10, 4500), tramo('t2', 20, 4300), tramo('t3', 50, 4000)],
        const [
          // t1 cambia de precio; t2 cambia de cantidad; t3 se quita.
          DatosTramo(id: 't1', cantidadMinima: 10, precioCentimos: 4600),
          DatosTramo(id: 't2', cantidadMinima: 30, precioCentimos: 4300),
          DatosTramo(cantidadMinima: 100, precioCentimos: 3800),
        ],
      );

      expect(llamadas, [
        'borrarPrecioVolumen t2',
        'borrarPrecioVolumen t3',
        'actualizarPrecioVolumen t1 desde=10 4600',
        'crearPrecioVolumen caja desde=100 3800',
        'crearPrecioVolumen caja desde=30 4300',
      ]);
    });

    test(
      'intercambiar cantidades no choca con la regla de no repetir',
      () async {
        final llamadas = await sincronizar(
          [tramo('t1', 10, 4500), tramo('t2', 20, 4300)],
          const [
            DatosTramo(id: 't1', cantidadMinima: 20, precioCentimos: 4500),
            DatosTramo(id: 't2', cantidadMinima: 10, precioCentimos: 4300),
          ],
        );

        // Primero se borran los dos; recién después se vuelven a crear.
        expect(
          llamadas.take(2),
          everyElement(startsWith('borrarPrecioVolumen')),
        );
        expect(
          llamadas.skip(2),
          everyElement(startsWith('crearPrecioVolumen')),
        );
      },
    );
  });

  group('formulario', () {
    testWidgets('agregar un precio por cantidad: muestra el ahorro y lo '
        'guarda', (tester) async {
      final catalogo = catalogoDemo();
      await montarSeccion(tester, const ProductosScreen(), catalogo: catalogo);
      await tocar(tester, find.byTooltip('Editar Cerveza Lager'));

      await tocar(tester, find.text('Precio por cantidad'));
      await tester.enterText(campo('Desde'), '10');
      await tester.enterText(campo('Precio c/u'), '45');
      await tester.pump();
      expect(find.text('10% menos que el precio normal'), findsOneWidget);
      expect(find.text('Otro precio por cantidad'), findsOneWidget);

      await tocar(tester, find.text('Guardar cambios'));

      expect(catalogo.llamadas, [
        'actualizarProducto p1 Cerveza Lager',
        'crearPrecioVolumen caja desde=10 4500',
      ]);
    });

    testWidgets('un precio que no es descuento no deja guardar', (
      tester,
    ) async {
      final catalogo = catalogoDemo();
      await montarSeccion(tester, const ProductosScreen(), catalogo: catalogo);
      await tocar(tester, find.byTooltip('Editar Cerveza Lager'));
      await tocar(tester, find.text('Precio por cantidad'));
      await tester.enterText(campo('Desde'), '10');
      await tester.enterText(campo('Precio c/u'), '55');

      await tocar(tester, find.text('Guardar cambios'));

      expect(find.text('Debe ser menor que el normal.'), findsOneWidget);
      expect(catalogo.llamadas, isEmpty);
    });

    testWidgets('editar un tramo existente y quitar otro', (tester) async {
      final catalogo = catalogoDemo(
        tramos: [tramo('t1', 10, 4500), tramo('t2', 50, 4000)],
      );
      await montarSeccion(tester, const ProductosScreen(), catalogo: catalogo);
      expect(find.text('Caja x12 · S/ 50.00'), findsOneWidget);
      expect(find.text('precio por cantidad'), findsOneWidget);

      await tocar(tester, find.byTooltip('Editar Cerveza Lager'));
      expect(find.text('10% menos que el precio normal'), findsOneWidget);
      expect(find.text('20% menos que el precio normal'), findsOneWidget);

      await tester.enterText(
        find.byWidgetPredicate(
          (w) => w is EditableText && w.controller.text == '45.00',
        ),
        '44.50',
      );
      await tocar(
        tester,
        find.byTooltip('Quitar precio por cantidad 2 de caja x12'),
      );
      await tocar(tester, find.text('Guardar cambios'));

      expect(catalogo.llamadas, [
        'actualizarProducto p1 Cerveza Lager',
        'borrarPrecioVolumen t2',
        'actualizarPrecioVolumen t1 desde=10 4450',
      ]);
    });

    testWidgets('una presentación nueva con precio por cantidad se crea y '
        'luego su tramo', (tester) async {
      final catalogo = catalogoDemo();
      await montarSeccion(tester, const ProductosScreen(), catalogo: catalogo);
      await tocar(tester, find.text('Nuevo producto'));

      await tester.enterText(campo('Nombre'), 'Agua');
      await tester.enterText(campo('Precio'), '2.00');
      await tocar(tester, find.text('Precio por cantidad'));
      await tester.enterText(campo('Desde'), '24');
      await tester.enterText(campo('Precio c/u'), '1.50');
      await tocar(tester, find.text('Crear producto'));

      expect(catalogo.llamadas, [
        'crearProducto d1 Agua unidad=unidad categoria=null activo=true',
        'crearPresentacion p-nuevo Unidad x1 200 orden=0',
        'crearPrecioVolumen pr-nueva-1 desde=24 150',
      ]);
    });
  });
}
