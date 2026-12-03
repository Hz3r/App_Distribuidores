import 'dart:typed_data';

import 'package:core/core.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:panel_web/src/features/configuracion/domain/configuracion_repositorio.dart';
import 'package:panel_web/src/features/productos/domain/catalogo_repositorio.dart';
import 'package:panel_web/src/features/productos/presentation/catalogo_providers.dart';
import 'package:panel_web/src/features/productos/presentation/productos_screen.dart';
import 'package:panel_web/src/features/sesion/presentation/control_acceso.dart';
import 'package:panel_web/src/shared/imagenes.dart';

import '../soporte/dobles.dart';
import '../soporte/dobles_configuracion.dart';
import '../soporte/montar.dart';

/// Ajustador que, como la ventana real, devuelve una imagen chica.
class _AjustadorQueAchica implements AjustadorDoble {
  final recibidos = <int>[];

  @override
  bool cancelar = false;

  @override
  final titulos = <String>[];

  @override
  Future<Uint8List?> ajustar(
    BuildContext context,
    Uint8List bytes, {
    String titulo = 'Ajusta la foto',
  }) async {
    recibidos.add(bytes.length);
    return pngDePrueba;
  }
}

const fotoGuardada =
    'https://demo.supabase.co/storage/v1/object/public/catalogo/d1/productos/foto-vieja.png';

CatalogoDoble catalogoDemo({String? foto}) => CatalogoDoble(
  categorias: [
    categoria('c1', 'Cervezas'),
    categoria('c2', 'Rones').copyWith(orden: 1),
    categoria('c3', 'Hielo').copyWith(orden: 2),
  ],
  productos: [
    producto(
      'p1',
      nombre: 'Cerveza Lager',
      categoriaId: 'c1',
      presentaciones: [presentacion('b', precio: 500)],
    ).copyWith(imagenUrl: foto),
    producto(
      'p2',
      nombre: 'Cerveza Negra',
      categoriaId: 'c1',
      presentaciones: [presentacion('n', productoId: 'p2')],
    ),
    producto(
      'p3',
      nombre: 'Ron Añejo',
      categoriaId: 'c2',
      presentaciones: [presentacion('r', productoId: 'p3')],
    ),
  ],
);

Finder campoCon(String etiqueta) =>
    find.widgetWithText(TextFormField, etiqueta);

Future<void> tocar(WidgetTester tester, Finder boton) async {
  await tester.ensureVisible(boton);
  await tester.pumpAndSettle();
  await tester.tap(boton);
  await tester.pumpAndSettle();
}

void main() {
  test('rutaEnCatalogo solo da rutas dentro de la carpeta pedida', () {
    expect(
      rutaEnCatalogo(fotoGuardada, carpetaFotos('d1')),
      'd1/productos/foto-vieja.png',
    );
    expect(rutaEnCatalogo(fotoGuardada, carpetaFotos('d2')), isNull);
    expect(rutaEnCatalogo(fotoGuardada, 'd1/marca/'), isNull);
    expect(validarImagen(Uint8List(10), que: 'La foto'), contains('La foto'));
  });

  group('guardar con foto', () {
    late CatalogoDoble catalogo;
    late ProviderContainer contenedor;

    void crear({String? foto}) {
      catalogo = catalogoDemo(foto: foto);
      contenedor = ProviderContainer(
        overrides: [
          controlAccesoProvider.overrideWith(
            () => ControlAccesoFalso(accesoCon(membresia('d1'))),
          ),
          catalogoRepositorioProvider.overrideWithValue(catalogo),
        ],
      );
      addTearDown(contenedor.dispose);
    }

    Future<void> guardar(CambioImagen foto, {bool nuevo = false}) => contenedor
        .read(accionesCatalogoProvider)
        .guardarProducto(
          original: nuevo ? null : catalogo.productos.first,
          datos: const DatosProducto(
            nombre: 'Cerveza Lager',
            unidadBase: 'botella',
          ),
          presentaciones: const [],
          foto: foto,
        );

    test(
      'una foto nueva se sube, se guarda su URL y se borra la vieja',
      () async {
        crear(foto: fotoGuardada);

        await guardar(NuevaImagen(pngDePrueba));

        expect(catalogo.llamadas, [
          'subirFoto d1 png ${pngDePrueba.length}',
          'actualizarProducto p1 Cerveza Lager foto=https://demo.supabase.co/'
              'storage/v1/object/public/catalogo/d1/productos/foto-1.png',
          'borrarArchivo d1/productos/foto-vieja.png',
        ]);
      },
    );

    test('mantener la foto la conserva y no borra nada', () async {
      crear(foto: fotoGuardada);

      await guardar(const MantenerImagen());

      expect(catalogo.llamadas, [
        'actualizarProducto p1 Cerveza Lager foto=$fotoGuardada',
      ]);
    });

    test('quitar la foto la deja vacía y borra el archivo', () async {
      crear(foto: fotoGuardada);

      await guardar(const QuitarImagen());

      expect(catalogo.llamadas, [
        'actualizarProducto p1 Cerveza Lager',
        'borrarArchivo d1/productos/foto-vieja.png',
      ]);
    });

    test('un producto nuevo nace con su foto', () async {
      crear();

      await guardar(NuevaImagen(pngDePrueba), nuevo: true);

      expect(catalogo.llamadas.first, startsWith('subirFoto d1 png'));
      expect(catalogo.llamadas[1], contains('foto=https://'));
      expect(catalogo.llamadas, hasLength(2));
    });

    test('un archivo que no es imagen no se sube ni se guarda', () async {
      crear();

      await expectLater(
        guardar(NuevaImagen(Uint8List.fromList('%PDF-1.7'.codeUnits))),
        throwsA(isA<ErrorCatalogo>()),
      );
      expect(catalogo.llamadas, isEmpty);
    });

    test('si no se puede borrar la vieja, igual queda guardado', () async {
      crear(foto: fotoGuardada);
      catalogo.fallarEn = 'borrarArchivo';

      await guardar(const QuitarImagen());

      expect(catalogo.llamadas, ['actualizarProducto p1 Cerveza Lager']);
    });
  });

  group('formulario y lista', () {
    testWidgets('subir una foto al crear un producto la guarda con él', (
      tester,
    ) async {
      final catalogo = catalogoDemo();
      await montarSeccion(
        tester,
        const ProductosScreen(),
        catalogo: catalogo,
        selector: SelectorImagenDoble(
          siguiente: ImagenElegida(nombre: 'lager.png', bytes: pngDePrueba),
        ),
      );
      await tocar(tester, find.text('Nuevo producto'));

      expect(find.text('Subir foto'), findsOneWidget);
      await tocar(tester, find.text('Subir foto'));
      expect(find.text('Cambiar foto'), findsOneWidget);
      expect(find.text('Quitar foto'), findsOneWidget);

      await tester.enterText(campoCon('Nombre'), 'Pisco Quebranta');
      await tester.enterText(campoCon('Precio'), '35.50');
      await tocar(tester, find.text('Crear producto'));

      expect(catalogo.llamadas.first, startsWith('subirFoto d1 png'));
      expect(
        catalogo.llamadas[1],
        contains(
          'Pisco Quebranta unidad=unidad categoria=null activo=true '
          'foto=https://',
        ),
      );
      expect(find.text('Producto creado.'), findsOneWidget);
    });

    testWidgets('la foto pasa por la ventana de ajuste; cancelarla no cambia '
        'nada', (tester) async {
      final ajustador = AjustadorDoble()..cancelar = true;
      await montarSeccion(
        tester,
        const ProductosScreen(),
        catalogo: catalogoDemo(),
        selector: SelectorImagenDoble(
          siguiente: ImagenElegida(nombre: 'lager.png', bytes: pngDePrueba),
        ),
        ajustador: ajustador,
      );
      await tocar(tester, find.text('Nuevo producto'));
      await tocar(tester, find.text('Subir foto'));

      expect(ajustador.titulos, ['Ajusta la foto']);
      expect(find.text('Subir foto'), findsOneWidget);
      expect(find.text('Quitar foto'), findsNothing);
    });

    testWidgets('una foto de celular de más de 2 MB se acepta para ajustarla', (
      tester,
    ) async {
      final grande = Uint8List(5 * 1024 * 1024)..setAll(0, pngDePrueba);
      final ajustador = _AjustadorQueAchica();
      await montarSeccion(
        tester,
        const ProductosScreen(),
        catalogo: catalogoDemo(),
        selector: SelectorImagenDoble(
          siguiente: ImagenElegida(nombre: 'celular.png', bytes: grande),
        ),
        ajustador: ajustador,
      );
      await tocar(tester, find.text('Nuevo producto'));
      await tocar(tester, find.text('Subir foto'));

      expect(ajustador.recibidos, [grande.length]);
      expect(find.text('Cambiar foto'), findsOneWidget);
    });

    testWidgets('una foto de más de 15 MB ni se abre', (tester) async {
      final enorme = Uint8List(16 * 1024 * 1024)..setAll(0, pngDePrueba);
      final ajustador = AjustadorDoble();
      await montarSeccion(
        tester,
        const ProductosScreen(),
        catalogo: catalogoDemo(),
        selector: SelectorImagenDoble(
          siguiente: ImagenElegida(nombre: 'enorme.png', bytes: enorme),
        ),
        ajustador: ajustador,
      );
      await tocar(tester, find.text('Nuevo producto'));
      await tocar(tester, find.text('Subir foto'));

      expect(
        find.text('La foto pesa más de 15 MB. Usa una imagen más liviana.'),
        findsOneWidget,
      );
      expect(ajustador.titulos, isEmpty);
    });

    testWidgets('una foto que no es imagen se rechaza en el formulario', (
      tester,
    ) async {
      final catalogo = catalogoDemo();
      await montarSeccion(
        tester,
        const ProductosScreen(),
        catalogo: catalogo,
        selector: SelectorImagenDoble(
          siguiente: ImagenElegida(
            nombre: 'foto.png',
            bytes: Uint8List.fromList('%PDF-1.7'.codeUnits),
          ),
        ),
      );
      await tocar(tester, find.text('Nuevo producto'));
      await tocar(tester, find.text('Subir foto'));

      expect(
        find.text('La foto debe ser una imagen PNG, JPG o WebP.'),
        findsOneWidget,
      );
      expect(find.text('Subir foto'), findsOneWidget);
    });

    testWidgets('editar un producto con foto permite quitarla', (tester) async {
      final catalogo = catalogoDemo(foto: fotoGuardada);
      await montarSeccion(tester, const ProductosScreen(), catalogo: catalogo);

      // La lista muestra la miniatura.
      expect(
        tester
            .widgetList<Image>(find.byType(Image))
            .where((i) => i.semanticLabel == 'Foto de Cerveza Lager'),
        hasLength(1),
      );

      await tocar(tester, find.byTooltip('Editar Cerveza Lager'));
      expect(find.text('Cambiar foto'), findsOneWidget);
      await tocar(tester, find.text('Quitar foto'));
      expect(find.text('Subir foto'), findsOneWidget);
      await tocar(tester, find.text('Guardar cambios'));

      expect(catalogo.llamadas, [
        'actualizarProducto p1 Cerveza Lager',
        'borrarArchivo d1/productos/foto-vieja.png',
      ]);
    });
  });

  group('categorías', () {
    Future<CatalogoDoble> abrir(WidgetTester tester) async {
      final catalogo = catalogoDemo();
      await montarSeccion(tester, const ProductosScreen(), catalogo: catalogo);
      await tocar(tester, find.text('Categorías'));
      return catalogo;
    }

    String nombreEn(WidgetTester tester, int indice) => tester
        .widget<TextField>(
          find.widgetWithText(
            TextField,
            'Nombre de la categoría ${indice + 1}',
          ),
        )
        .controller!
        .text;

    testWidgets('se ordenan con las flechas y se guarda solo lo que cambió', (
      tester,
    ) async {
      final catalogo = await abrir(tester);
      expect(nombreEn(tester, 0), 'Cervezas');
      expect(find.text('2 productos visibles'), findsOneWidget);
      FilledButton guardar() => tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Guardar'),
      );
      expect(guardar().onPressed, isNull);

      await tocar(tester, find.byTooltip('Subir Hielo'));
      await tocar(tester, find.byTooltip('Subir Hielo'));
      expect(nombreEn(tester, 0), 'Hielo');
      expect(nombreEn(tester, 1), 'Cervezas');
      expect(nombreEn(tester, 2), 'Rones');

      await tocar(tester, find.widgetWithText(FilledButton, 'Guardar'));

      expect(catalogo.llamadas, [
        // En el orden nuevo de la lista.
        'actualizarCategoria c3 nombre=null orden=0 activo=null',
        'actualizarCategoria c1 nombre=null orden=1 activo=null',
        'actualizarCategoria c2 nombre=null orden=2 activo=null',
      ]);
      expect(find.text('Guardamos las categorías.'), findsOneWidget);
    });

    testWidgets('ocultar una avisa cuántos productos dejan de ver tus '
        'clientes', (tester) async {
      final catalogo = await abrir(tester);

      await tocar(
        tester,
        find
            .descendant(of: find.byType(Dialog), matching: find.byType(Switch))
            .first,
      );
      expect(
        find.text('Tus clientes dejarán de ver 2 productos.'),
        findsOneWidget,
      );
      await tocar(tester, find.widgetWithText(FilledButton, 'Guardar'));

      expect(catalogo.llamadas, [
        'actualizarCategoria c1 nombre=null orden=null activo=false',
      ]);
    });

    testWidgets('renombrar y agregar: valida repetidos y crea al final', (
      tester,
    ) async {
      final catalogo = await abrir(tester);

      await tester.enterText(
        find.widgetWithText(TextField, 'Nueva categoría'),
        'rones',
      );
      await tocar(tester, find.text('Agregar'));
      expect(
        find.text('Ya tienes una categoría con ese nombre.'),
        findsOneWidget,
      );

      await tester.enterText(
        find.widgetWithText(TextField, 'Nueva categoría'),
        'Vinos',
      );
      await tocar(tester, find.text('Agregar'));
      expect(find.text('Nueva: se crea al guardar.'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Nombre de la categoría 3'),
        'Hielo y bebidas',
      );
      await tocar(tester, find.widgetWithText(FilledButton, 'Guardar'));

      expect(catalogo.llamadas, [
        'actualizarCategoria c3 nombre=Hielo y bebidas orden=null activo=null',
        'crearCategoria Vinos',
      ]);
      expect(catalogo.categorias.last.orden, 3);
    });

    testWidgets('con el orden numerado desde 1, abrir no cuenta como cambio y '
        'una nueva va al final', (tester) async {
      final catalogo = CatalogoDoble(
        categorias: [
          categoria('c1', 'Ron').copyWith(orden: 1),
          categoria('c2', 'Pisco').copyWith(orden: 2),
          categoria('c3', 'Vino').copyWith(orden: 5),
        ],
      );
      await montarSeccion(tester, const ProductosScreen(), catalogo: catalogo);
      await tocar(tester, find.text('Categorías'));

      FilledButton guardar() => tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Guardar'),
      );
      expect(guardar().onPressed, isNull);

      await tester.enterText(
        find.widgetWithText(TextField, 'Nueva categoría'),
        'Whisky',
      );
      await tocar(tester, find.text('Agregar'));
      await tocar(tester, find.widgetWithText(FilledButton, 'Guardar'));

      // Las existentes no se tocan; la nueva queda después de la última.
      expect(catalogo.llamadas, ['crearCategoria Whisky']);
      expect(catalogo.categorias.last.orden, 6);
    });

    group('foto', () {
      const fotoDeCategoria =
          'https://demo.supabase.co/storage/v1/object/public/catalogo/d1/categorias/vieja.png';

      Future<CatalogoDoble> abrirCon(
        WidgetTester tester, {
        Uint8List? elegida,
        bool cervezasConFoto = false,
      }) async {
        final catalogo = catalogoDemo();
        if (cervezasConFoto) {
          catalogo.categorias = [
            for (final c in catalogo.categorias)
              c.id == 'c1' ? c.copyWith(imagenUrl: fotoDeCategoria) : c,
          ];
        }
        await montarSeccion(
          tester,
          const ProductosScreen(),
          catalogo: catalogo,
          selector: SelectorImagenDoble(
            siguiente: elegida == null
                ? null
                : ImagenElegida(nombre: 'foto.png', bytes: elegida),
          ),
        );
        await tocar(tester, find.text('Categorías'));
        return catalogo;
      }

      testWidgets('ponerle foto a una categoría la sube a su carpeta y la '
          'guarda', (tester) async {
        final catalogo = await abrirCon(tester, elegida: pngDePrueba);

        await tocar(tester, find.byTooltip('Subir foto de Cervezas'));
        // Ya tiene foto: ahora el recuadro ofrece cambiarla o quitarla.
        expect(find.byTooltip('Foto de Cervezas'), findsOneWidget);
        expect(find.byTooltip('Subir foto de Rones'), findsOneWidget);

        await tocar(tester, find.widgetWithText(FilledButton, 'Guardar'));

        expect(catalogo.llamadas, [
          'subirFoto d1 png ${pngDePrueba.length} en d1/categorias/',
          'actualizarCategoria c1 nombre=null orden=null activo=null '
              'foto=https://demo.supabase.co/storage/v1/object/public/'
              'catalogo/d1/categorias/foto-1.png',
        ]);
        expect(find.text('Guardamos las categorías.'), findsOneWidget);
      });

      testWidgets('quitar la foto guardada la borra del almacenamiento', (
        tester,
      ) async {
        final catalogo = await abrirCon(tester, cervezasConFoto: true);

        await tocar(tester, find.byTooltip('Foto de Cervezas'));
        await tocar(tester, find.text('Quitar foto'));
        expect(find.byTooltip('Subir foto de Cervezas'), findsOneWidget);

        await tocar(tester, find.widgetWithText(FilledButton, 'Guardar'));

        expect(catalogo.llamadas, [
          'actualizarCategoria c1 nombre=null orden=null activo=null foto=null',
          'borrarArchivo d1/categorias/vieja.png',
        ]);
      });

      testWidgets('cambiar la foto sube la nueva y borra la anterior', (
        tester,
      ) async {
        final catalogo = await abrirCon(
          tester,
          elegida: pngDePrueba,
          cervezasConFoto: true,
        );

        await tocar(tester, find.byTooltip('Foto de Cervezas'));
        await tocar(tester, find.text('Cambiar foto'));
        await tocar(tester, find.widgetWithText(FilledButton, 'Guardar'));

        expect(catalogo.llamadas, [
          'subirFoto d1 png ${pngDePrueba.length} en d1/categorias/',
          'actualizarCategoria c1 nombre=null orden=null activo=null '
              'foto=https://demo.supabase.co/storage/v1/object/public/'
              'catalogo/d1/categorias/foto-1.png',
          'borrarArchivo d1/categorias/vieja.png',
        ]);
      });

      testWidgets('una categoría nueva se crea ya con su foto', (tester) async {
        final catalogo = await abrirCon(tester, elegida: pngDePrueba);

        await tester.enterText(
          find.widgetWithText(TextField, 'Nueva categoría'),
          'Vinos',
        );
        await tocar(tester, find.text('Agregar'));
        await tocar(tester, find.byTooltip('Subir foto de Vinos'));
        await tocar(tester, find.widgetWithText(FilledButton, 'Guardar'));

        expect(catalogo.llamadas, [
          'subirFoto d1 png ${pngDePrueba.length} en d1/categorias/',
          'crearCategoria Vinos foto=https://demo.supabase.co/storage/v1/'
              'object/public/catalogo/d1/categorias/foto-1.png',
        ]);
      });

      testWidgets('un archivo que no es imagen se rechaza y no hay nada que '
          'guardar', (tester) async {
        final catalogo = await abrirCon(
          tester,
          elegida: Uint8List.fromList(List.filled(40, 7)),
        );

        await tocar(tester, find.byTooltip('Subir foto de Cervezas'));

        expect(
          find.text('La foto debe ser una imagen PNG, JPG o WebP.'),
          findsOneWidget,
        );
        expect(
          tester
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Guardar'),
              )
              .onPressed,
          isNull,
        );
        expect(catalogo.llamadas, isEmpty);
      });
    });

    testWidgets('Cancelar no guarda nada', (tester) async {
      final catalogo = await abrir(tester);

      await tocar(tester, find.byTooltip('Bajar Cervezas'));
      await tocar(tester, find.text('Cancelar'));

      expect(catalogo.llamadas, isEmpty);
      expect(find.text('Guardamos las categorías.'), findsNothing);
    });

    testWidgets('si falla al guardar lo dice y no se cierra', (tester) async {
      final catalogo = await abrir(tester);
      catalogo
        ..fallarEn = 'actualizarCategoria'
        ..motivo = MotivoErrorCatalogo.sinPermiso;

      await tocar(tester, find.byTooltip('Bajar Cervezas'));
      await tocar(tester, find.widgetWithText(FilledButton, 'Guardar'));

      expect(
        find.text(
          'Tu cuenta no puede hacer este cambio. Pídeselo al administrador.',
        ),
        findsOneWidget,
      );
      expect(find.widgetWithText(FilledButton, 'Guardar'), findsOneWidget);
    });

    testWidgets('el vendedor no ve el botón Categorías', (tester) async {
      await montarSeccion(
        tester,
        const ProductosScreen(),
        catalogo: catalogoDemo(),
        rol: RolMembresia.vendedor,
      );

      expect(find.text('Categorías'), findsNothing);
    });
  });

  testWidgets('en pantalla angosta los botones bajan y no se cortan', (
    tester,
  ) async {
    await montarSeccion(
      tester,
      const ProductosScreen(),
      catalogo: catalogoDemo(),
      tamano: const Size(600, 900),
    );

    expect(tester.takeException(), isNull);
    final titulo = tester.getRect(find.text('Productos'));
    final categorias = tester.getRect(find.text('Categorías'));
    final nuevo = tester.getRect(find.text('Nuevo producto'));
    expect(categorias.top, greaterThan(titulo.bottom));
    expect(nuevo.right, lessThanOrEqualTo(600));
  });

  testWidgets('en celular la ventana de Categorías deja sus botones a la '
      'vista y se puede cerrar', (tester) async {
    await montarSeccion(
      tester,
      const ProductosScreen(),
      catalogo: catalogoDemo(),
      // Un celular bajo: antes la lista empujaba los botones fuera.
      tamano: const Size(390, 560),
    );

    await tester.tap(find.text('Categorías'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Cancelar y Guardar caben en la pantalla.
    expect(tester.getRect(find.text('Guardar')).bottom, lessThanOrEqualTo(560));
    expect(
      tester.getRect(find.text('Cancelar')).bottom,
      lessThanOrEqualTo(560),
    );

    await tester.tap(find.byTooltip('Cerrar sin guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Guardar'), findsNothing);
  });

  testWidgets('en celular "N productos visibles" se lee entero bajo cada '
      'categoría', (tester) async {
    await montarSeccion(
      tester,
      const ProductosScreen(),
      catalogo: catalogoDemo(),
      tamano: const Size(390, 844),
    );

    await tester.tap(find.text('Categorías'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Antes iba alineado con el nombre y se cortaba a "2 produc…".
    final texto = find.text('2 productos visibles');
    expect(texto, findsOneWidget);
    // Con la letra ancha de las pruebas ocupa dos líneas, pero entero.
    expect(
      tester.renderObject<RenderParagraph>(texto).didExceedMaxLines,
      isFalse,
    );
    // Arranca junto al borde de la fila, no bajo el nombre.
    final nombre = tester.getRect(
      find.widgetWithText(TextField, 'Nombre').first,
    );
    expect(tester.getRect(texto).left, lessThan(nombre.left - 60));
  });
}
