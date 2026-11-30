import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:panel_web/src/features/productos/data/excel_productos.dart';
import 'package:panel_web/src/features/productos/domain/archivos_importacion.dart';
import 'package:panel_web/src/features/productos/domain/catalogo_repositorio.dart';
import 'package:panel_web/src/features/productos/domain/importar_productos.dart';
import 'package:panel_web/src/features/productos/presentation/catalogo_providers.dart';
import 'package:panel_web/src/features/productos/presentation/productos_screen.dart';
import 'package:panel_web/src/features/sesion/presentation/control_acceso.dart';

import '../soporte/dobles.dart';
import '../soporte/montar.dart';

const encabezados = [
  'Producto',
  'Categoría',
  'Marca',
  'SKU',
  'Se cuenta en',
  'Presentación',
  'Trae',
  'Precio (S/)',
  'Disponible inicial',
];

List<String?> fila(
  String producto,
  String presentacion,
  String trae,
  String precio, {
  String? categoria,
  String? sku,
  String? unidad,
  String? disponible,
}) => [
  producto,
  categoria,
  null,
  sku,
  unidad,
  presentacion,
  trae,
  precio,
  disponible,
];

/// Lo que ya hay: una cerveza con SKU y un ron sin SKU.
List<Producto> existentes() => [
  producto(
    'p1',
    nombre: 'Cerveza Lager',
    sku: 'LAG-1',
    unidadBase: 'botella',
    presentaciones: [
      presentacion('b', nombre: 'Botella', precio: 450),
      presentacion('c', nombre: 'Caja x12', factor: 12, precio: 5000, orden: 1),
    ],
  ),
  producto(
    'p2',
    nombre: 'Ron Añejo',
    presentaciones: [presentacion('r', productoId: 'p2', precio: 4590)],
  ),
];

final categoriasDemo = [categoria('c1', 'Cervezas'), categoria('c2', 'Rones')];

PlanImportacion planificar(List<List<String?>> filas) => planificarImportacion(
  filas,
  existentes: existentes(),
  categorias: categoriasDemo,
);

/// Doble de [ArchivosImportacion].
class ArchivosDoble implements ArchivosImportacion {
  ArchivosDoble(this.filas);

  List<List<String?>>? filas;
  bool fallar = false;
  int plantillas = 0;

  @override
  Future<List<List<String?>>?> elegirExcel() async {
    if (fallar) throw const FormatException('no es xlsx');
    return filas;
  }

  @override
  Future<void> descargarPlantilla() async => plantillas++;
}

Future<void> tocar(WidgetTester tester, Finder boton) async {
  await tester.ensureVisible(boton);
  await tester.pumpAndSettle();
  await tester.tap(boton);
  await tester.pumpAndSettle();
}

void main() {
  group('planificarImportacion', () {
    test('agrupa por SKU o por nombre y crea lo que no existe', () {
      final plan = planificar([
        encabezados,
        fila(
          'Pisco Quebranta',
          'Botella',
          '1',
          '35.50',
          categoria: 'Piscos',
          sku: 'PIS-1',
          unidad: 'Botella',
          disponible: '48',
        ),
        fila('Pisco Quebranta', 'Caja x6', '6', '200', sku: 'PIS-1'),
        fila('Hielo', 'Bolsa', '1', '5', categoria: 'cervezas'),
      ]);

      expect(plan.errorGeneral, isNull);
      expect(plan.errores, isEmpty);
      expect(plan.nuevos, 2);
      final pisco = plan.productos.first;
      expect(pisco.accion, AccionImportacion.nuevo);
      expect(pisco.unidad, 'botella');
      expect(pisco.disponible, 48);
      expect(
        pisco.presentaciones.map(
          (p) =>
              '${p.nombre} x${p.factor} '
              '${p.precioCentimos}',
        ),
        ['Botella x1 3550', 'Caja x6 x6 20000'],
      );
      expect(pisco.filas, [2, 3]);
      // "cervezas" ya existe (sin importar mayúsculas); "Piscos" no.
      expect(plan.categoriasNuevas, ['Piscos']);
    });

    test('un producto que ya existe actualiza precios y agrega presentaciones, '
        'sin tocar su disponibilidad', () {
      final plan = planificar([
        encabezados,
        fila(
          'Cerveza Lager',
          'Botella',
          '1',
          '4.80',
          sku: 'lag-1',
          disponible: '999',
        ),
        fila('Cerveza Lager', 'Caja x12', '12', '50', sku: 'LAG-1'),
        fila('Cerveza Lager', 'Six pack', '6', '26', sku: 'LAG-1'),
      ]);

      final lager = plan.productos.single;
      expect(lager.accion, AccionImportacion.actualiza);
      expect(lager.existente?.id, 'p1');
      expect(lager.disponible, 0);
      expect(lager.presentaciones.map((p) => p.cambia), [true, false, true]);
      expect(plan.actualizados, 1);
    });

    test('si no cambia nada, no se guarda', () {
      final plan = planificar([
        encabezados,
        fila('ron añejo', 'Botella', '1', '45.90'),
      ]);

      expect(plan.productos.single.accion, AccionImportacion.sinCambios);
      expect(plan.aGuardar, isEmpty);
    });

    test('errores fila por fila; el producto con errores no se importa', () {
      final plan = planificar([
        encabezados,
        fila('Vino Tinto', 'Botella', 'uno', '30'),
        fila('Vino Tinto', 'Botella', '1', 'treinta'),
        fila('', 'Botella', '1', '3', sku: 'X-1'),
        fila('Agua', '', '1', '2'),
        fila('Cerveza Lager', 'Caja x12', '24', '90', sku: 'LAG-1'),
        fila('Gaseosa', 'Botella', '1', '3', disponible: 'mucho'),
        fila('Soda', 'Lata', '1', '2.50'),
      ]);

      expect(plan.errores.map((e) => e.toString()), [
        'Fila 2: "Trae" debe ser un número entero desde 1.',
        'Fila 3: la presentación "Botella" está repetida.',
        'Fila 3: el precio no es válido (ej.: 4.50).',
        'Fila 4: falta el nombre del producto.',
        'Fila 5: falta la presentación.',
        'Fila 6: "Caja x12" ya existe y trae 12, no 24. Cámbialo desde el '
            'producto.',
        'Fila 7: "Disponible inicial" debe ser un número entero.',
      ]);
      expect(plan.productos.map((p) => p.nombre), ['Soda']);
    });

    test('reconoce los encabezados en otro orden y sin tildes; la fila de '
        'encabezados puede no ser la primera', () {
      final plan = planificar([
        [null, null],
        ['PRECIO', 'trae', 'presentacion', 'producto'],
        ['4,50', '1', 'Botella', 'Malta'],
      ]);

      expect(plan.errores, isEmpty);
      expect(plan.productos.single.presentaciones.single.precioCentimos, 450);
      expect(plan.productos.single.filas, [3]);
    });

    test('sin las columnas obligatorias o vacío lo dice', () {
      expect(
        planificar([
          ['Producto', 'Precio'],
          ['Malta', '4'],
        ]).errorGeneral,
        contains('Faltan columnas: Presentación, Trae.'),
      );
      expect(planificar(const []).errorGeneral, 'El archivo está vacío.');
    });
  });

  group('plantilla', () {
    test('la plantilla se lee de vuelta y su ejemplo forma un producto', () {
      final filas = leerFilasExcel(armarPlantillaProductos());

      expect(filas.first, encabezados);
      // 12 se escribe como número y vuelve como "12", no "12.0".
      expect(filas[2][6], '12');
      final plan = planificarImportacion(
        filas,
        existentes: const [],
        categorias: const [],
      );
      expect(plan.errores, isEmpty);
      final ejemplo = plan.productos.single;
      expect(ejemplo.presentaciones, hasLength(2));
      expect(ejemplo.disponible, 240);
      expect(plan.categoriasNuevas, ['Cerveza']);
    });
  });

  group('guardar la importación', () {
    late CatalogoDoble catalogo;
    late ProviderContainer contenedor;

    setUp(() {
      catalogo = CatalogoDoble(
        productos: existentes(),
        categorias: categoriasDemo,
      );
      contenedor = ProviderContainer(
        overrides: [
          controlAccesoProvider.overrideWith(
            () => ControlAccesoFalso(accesoCon(membresia('d1'))),
          ),
          catalogoRepositorioProvider.overrideWithValue(catalogo),
        ],
      );
      addTearDown(contenedor.dispose);
    });

    test('crea categorías y productos, actualiza los existentes y avisa el '
        'avance', () async {
      final plan = planificar([
        encabezados,
        fila(
          'Pisco',
          'Botella',
          '1',
          '35',
          categoria: 'Piscos',
          disponible: '10',
        ),
        fila('Cerveza Lager', 'Botella', '1', '4.80', sku: 'LAG-1'),
        fila('Cerveza Lager', 'Six pack', '6', '26', sku: 'LAG-1'),
      ]);
      final avances = <String>[];

      final resultado = await contenedor
          .read(accionesCatalogoProvider)
          .importar(plan, alAvanzar: (h, t) => avances.add('$h/$t'));

      expect(catalogo.llamadas, [
        'crearCategoria Piscos',
        'crearProducto d1 Pisco unidad=unidad categoria=c-nueva activo=true',
        'crearPresentacion p-nuevo Botella x1 3500 orden=0',
        'registrarMovimiento p-nuevo ingreso 10 Importado desde Excel',
        'actualizarPresentacion b Botella x1 480 activo=true orden=0',
        'crearPresentacion p1 Six pack x6 2600 orden=2',
      ]);
      expect(avances, ['1/2', '2/2']);
      expect(resultado.creados, 1);
      expect(resultado.actualizados, 1);
      expect(resultado.fallidos, isEmpty);
    });

    test('si un producto falla, sigue con los demás y lo informa', () async {
      catalogo
        ..fallarEn = 'crearProducto'
        ..motivo = MotivoErrorCatalogo.skuRepetido;
      final plan = planificar([
        encabezados,
        fila('Pisco', 'Botella', '1', '35'),
        fila('Cerveza Lager', 'Botella', '1', '4.80', sku: 'LAG-1'),
      ]);

      final resultado = await contenedor
          .read(accionesCatalogoProvider)
          .importar(plan);

      expect(resultado.creados, 0);
      expect(resultado.actualizados, 1);
      expect(resultado.fallidos.single.$1, 'Pisco');
      expect(resultado.fallidos.single.$2, contains('SKU'));
    });
  });

  group('ventana', () {
    Future<(CatalogoDoble, ArchivosDoble)> abrir(
      WidgetTester tester,
      List<List<String?>>? filas,
    ) async {
      final catalogo = CatalogoDoble(
        productos: existentes(),
        categorias: categoriasDemo,
      );
      final archivos = ArchivosDoble(filas);
      await montarSeccion(
        tester,
        const ProductosScreen(),
        catalogo: catalogo,
        archivos: archivos,
        tamano: const Size(1280, 1000),
      );
      await tocar(tester, find.text('Importar'));
      return (catalogo, archivos);
    }

    testWidgets('descarga la plantilla, muestra la vista previa e importa', (
      tester,
    ) async {
      final (catalogo, archivos) = await abrir(tester, [
        encabezados,
        fila('Pisco', 'Botella', '1', '35', categoria: 'Piscos'),
        fila('Cerveza Lager', 'Botella', '1', '4.80', sku: 'LAG-1'),
        fila('Vino', 'Botella', 'x', '30'),
      ]);

      await tocar(tester, find.text('Descargar plantilla'));
      expect(archivos.plantillas, 1);
      expect(
        find.text('Se descargó plantilla_productos.xlsx.'),
        findsOneWidget,
      );

      await tocar(tester, find.text('Elegir archivo Excel'));
      expect(find.text('1 nuevo'), findsOneWidget);
      expect(find.text('1 se actualiza'), findsOneWidget);
      expect(find.text('1 fila con errores'), findsOneWidget);
      expect(find.text('Se creará la categoría Piscos.'), findsOneWidget);
      expect(
        find.text('Fila 4: "Trae" debe ser un número entero desde 1.'),
        findsOneWidget,
      );
      expect(find.text('Botella S/ 4.50 → S/ 4.80'), findsOneWidget);

      await tocar(tester, find.text('Importar 2 productos'));

      expect(
        find.text('Listo: 1 producto creado, 1 actualizado.'),
        findsOneWidget,
      );
      expect(find.text('1 fila con errores no se importó.'), findsOneWidget);
      expect(catalogo.llamadas.first, 'crearCategoria Piscos');
      await tocar(tester, find.text('Listo'));
      expect(find.text('Importar productos desde Excel'), findsNothing);
    });

    testWidgets('un archivo sin las columnas lo explica y no avanza', (
      tester,
    ) async {
      await abrir(tester, [
        ['Nombre', 'Costo'],
      ]);

      await tocar(tester, find.text('Elegir archivo Excel'));

      expect(find.textContaining('Faltan columnas'), findsOneWidget);
      expect(find.text('Elegir archivo Excel'), findsOneWidget);
    });

    testWidgets('un archivo que no se puede leer lo dice', (tester) async {
      final (_, archivos) = await abrir(tester, null);
      archivos.fallar = true;

      await tocar(tester, find.text('Elegir archivo Excel'));

      expect(find.textContaining('guárdalo como .xlsx'), findsOneWidget);
    });

    testWidgets('el vendedor no ve Importar', (tester) async {
      await montarSeccion(
        tester,
        const ProductosScreen(),
        catalogo: CatalogoDoble(productos: existentes()),
        rol: RolMembresia.vendedor,
      );

      expect(find.text('Importar'), findsNothing);
    });
  });
}
