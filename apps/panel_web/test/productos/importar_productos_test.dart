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
  'Producto (obligatorio)',
  'Categoría',
  'Marca',
  'SKU',
  'Se vende por (botella, kg…)',
  'Precio en S/ (obligatorio)',
  'Stock inicial',
];

List<String?> fila(
  String producto,
  String precio, {
  String? categoria,
  String? marca,
  String? sku,
  String? unidad,
  String? stock,
}) => [producto, categoria, marca, sku, unidad, precio, stock];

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
    test('una fila es un producto que se vende por unidad', () {
      final plan = planificar([
        encabezados,
        fila(
          'Pisco Quebranta',
          '35.50',
          categoria: 'Piscos',
          marca: 'Tabernero',
          sku: 'PIS-1',
          unidad: 'Botella',
          stock: '48',
        ),
        fila('Hielo', '5', categoria: 'cervezas'),
      ]);

      expect(plan.errorGeneral, isNull);
      expect(plan.errores, isEmpty);
      expect(plan.nuevos, 2);
      final pisco = plan.productos.first;
      expect(pisco.accion, AccionImportacion.nuevo);
      expect(pisco.unidad, 'botella');
      expect(pisco.marca, 'Tabernero');
      expect(pisco.disponible, 48);
      final botella = pisco.presentaciones.single;
      expect(
        (botella.nombre, botella.factor, botella.precioCentimos),
        ('Botella', 1, 3550),
      );
      expect(pisco.filas, [2]);
      // Sin "Se vende por", se vende por unidad.
      final hielo = plan.productos.last;
      expect(hielo.unidad, 'unidad');
      expect(hielo.presentaciones.single.nombre, 'Unidad');
      expect(hielo.disponible, 0);
      // "cervezas" ya existe (sin importar mayúsculas); "Piscos" no.
      expect(plan.categoriasNuevas, ['Piscos']);
    });

    test('un producto que ya existe solo cambia su precio por unidad, sin '
        'tocar su stock ni sus cajas', () {
      final plan = planificar([
        encabezados,
        fila('Cerveza Lager', '4.80', sku: 'lag-1', stock: '999'),
      ]);

      final lager = plan.productos.single;
      expect(lager.accion, AccionImportacion.actualiza);
      expect(lager.existente?.id, 'p1');
      expect(lager.disponible, 0);
      final botella = lager.presentaciones.single;
      expect(botella.existente?.id, 'b');
      expect(botella.nombre, 'Botella');
      expect(plan.actualizados, 1);
    });

    test('si el precio es el mismo, no se guarda', () {
      final plan = planificar([encabezados, fila('ron añejo', '45.90')]);

      expect(plan.productos.single.accion, AccionImportacion.sinCambios);
      expect(plan.aGuardar, isEmpty);
    });

    test('errores fila por fila; la fila con errores no se importa', () {
      final plan = planificar([
        encabezados,
        fila('Vino Tinto', 'treinta'),
        fila('Agua', ''),
        fila('', '3', sku: 'X-1'),
        fila('Gaseosa', '3', stock: 'mucho'),
        fila('Soda', '2.50'),
        fila('soda', '2.80'),
      ]);

      expect(plan.errores.map((e) => e.toString()), [
        'Fila 2: el precio no es válido (ej.: 4.50).',
        'Fila 3: falta el precio.',
        'Fila 4: falta el nombre del producto.',
        'Fila 5: el stock inicial debe ser un número entero.',
        'Fila 7: este producto ya está en la fila 6. Las cajas y otras formas '
            'de venta se agregan luego en el panel.',
      ]);
      expect(plan.productos.map((p) => p.nombre), ['Soda']);
    });

    test('un producto existente que no se vende por unidad no se toca', () {
      final plan = planificarImportacion(
        [encabezados, fila('Vino en caja', '120')],
        existentes: [
          producto(
            'p3',
            nombre: 'Vino en caja',
            presentaciones: [
              presentacion('v', productoId: 'p3', nombre: 'Caja', factor: 6),
            ],
          ),
        ],
        categorias: const [],
      );

      expect(
        plan.errores.single.toString(),
        'Fila 2: "Vino en caja" ya existe y no se vende por unidad. Cambia su '
        'precio desde el producto.',
      );
      expect(plan.productos, isEmpty);
    });

    test('reconoce los encabezados en otro orden, sin tildes y con otros '
        'nombres; la fila de encabezados puede no ser la primera', () {
      final plan = planificar([
        [null, null],
        ['PRECIO', 'unidad', 'nombre', 'Codigo', 'stock'],
        ['4,50', 'Lata', 'Malta', 'MAL-1', '12'],
      ]);

      expect(plan.errores, isEmpty);
      final malta = plan.productos.single;
      expect(malta.nombre, 'Malta');
      expect(malta.sku, 'MAL-1');
      expect(malta.unidad, 'lata');
      expect(malta.disponible, 12);
      expect(malta.presentaciones.single.precioCentimos, 450);
      expect(malta.filas, [3]);
    });

    test('sin las columnas obligatorias o vacío lo dice', () {
      expect(
        planificar([
          ['Producto', 'Costo'],
          ['Malta', '4'],
        ]).errorGeneral,
        contains('Faltan columnas: Precio en S/.'),
      );
      expect(planificar(const []).errorGeneral, 'El archivo está vacío.');
    });
  });

  group('plantilla', () {
    test('la hoja Productos solo trae los encabezados', () {
      final filas = leerFilasExcel(armarPlantillaProductos());

      expect(filas, [encabezados]);
      final plan = planificarImportacion(
        filas,
        existentes: const [],
        categorias: const [],
      );
      expect(plan.errorGeneral, isNull);
      expect(plan.productos, isEmpty);
    });

    test('una plantilla llenada se lee de vuelta', () {
      final filas = leerFilasExcel(armarPlantillaProductos());
      // Lo que haría el distribuidor: llenar debajo de los encabezados.
      final llenas = [
        ...filas,
        fila('Cerveza Lager 650 ml', '4.5', unidad: 'botella', stock: '240'),
      ];

      final plan = planificarImportacion(
        llenas,
        existentes: const [],
        categorias: const [],
      );
      expect(plan.errores, isEmpty);
      expect(plan.productos.single.disponible, 240);
      expect(plan.productos.single.presentaciones.single.precioCentimos, 450);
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
          '35',
          categoria: 'Piscos',
          unidad: 'botella',
          stock: '10',
        ),
        fila('Cerveza Lager', '4.80', sku: 'LAG-1'),
      ]);
      final avances = <String>[];

      final resultado = await contenedor
          .read(accionesCatalogoProvider)
          .importar(plan, alAvanzar: (h, t) => avances.add('$h/$t'));

      expect(catalogo.llamadas, [
        'crearCategoria Piscos',
        'crearProducto d1 Pisco unidad=botella categoria=c-nueva activo=true',
        'crearPresentacion p-nuevo Botella x1 3500 orden=0',
        'registrarMovimiento p-nuevo ingreso 10 Importado desde Excel',
        'actualizarPresentacion b Botella x1 480 activo=true orden=0',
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
        fila('Pisco', '35'),
        fila('Cerveza Lager', '4.80', sku: 'LAG-1'),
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
        fila('Pisco', '35', categoria: 'Piscos', unidad: 'botella'),
        fila('Cerveza Lager', '4.80', sku: 'LAG-1'),
        fila('Vino', 'x'),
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
        find.text('Fila 4: el precio no es válido (ej.: 4.50).'),
        findsOneWidget,
      );
      expect(find.text('Botella S/ 35.00'), findsOneWidget);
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
