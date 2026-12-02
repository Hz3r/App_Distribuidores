import 'package:app_movil/src/features/carrito/domain/carrito.dart';
import 'package:app_movil/src/features/carrito/domain/lineas_carrito.dart';
import 'package:app_movil/src/features/catalogo/domain/catalogo.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

import '../catalogo/fabricas.dart';

Catalogo catalogoCon(
  List<Producto> productos, {
  List<Categoria>? categorias,
  Map<String, int> preciosLista = const {},
}) => Catalogo(
  distribuidorId: 'd1',
  clienteNegocioId: 'cn-d1',
  categorias: categorias ?? [categoria('c1')],
  productos: productos,
  preciosLista: preciosLista,
);

Carrito carritoCon(Map<String, int> cantidades) {
  var carrito = const Carrito.vacio();
  cantidades.forEach((id, n) {
    carrito = carrito.agregar(id, n, disponible: 1000000);
  });
  return carrito;
}

void main() {
  group('productosSoloContado', () {
    final catalogo = catalogoCon([
      producto('p1', nombre: 'Cerveza'),
      producto(
        'p2',
        nombre: 'Cigarros',
        aceptaCredito: false,
        presentaciones: [
          presentacion('p2-u', productoId: 'p2'),
          presentacion('p2-c', productoId: 'p2', nombre: 'Cartón', factor: 10),
        ],
      ),
      producto('p3', nombre: 'Hielo', aceptaCredito: false),
    ]);

    test('sin productos solo contado en el carrito, vacío', () {
      final resumen = resumirCarrito(catalogo, carritoCon({'p1-u': 2}));
      expect(resumen.productosSoloContado, isEmpty);
    });

    test('nombra cada producto una vez, en el orden de las líneas', () {
      final resumen = resumirCarrito(
        catalogo,
        carritoCon({'p3-u': 1, 'p2-c': 1, 'p1-u': 1, 'p2-u': 3}),
      );
      expect(resumen.productosSoloContado, ['Cigarros', 'Hielo']);
    });

    test('una línea que ya no está en el catálogo no cuenta', () {
      final resumen = resumirCarrito(catalogo, carritoCon({'fantasma': 1}));
      expect(resumen.productosSoloContado, isEmpty);
    });
  });

  group('resumirCarrito', () {
    test('línea normal: el precio por volumen se aplica a la cantidad', () {
      final catalogo = catalogoCon([
        producto(
          'p1',
          nombre: 'Cerveza',
          stockFisico: 1000,
          presentaciones: [
            presentacion(
              'p1-u',
              productoId: 'p1',
              precioBase: 1000,
              preciosVolumen: [volumen(10, 800)],
            ),
          ],
        ),
      ]);

      final resumen = resumirCarrito(catalogo, carritoCon({'p1-u': 12}));

      final linea = resumen.lineas.single;
      expect(linea.problema, isNull);
      expect(linea.precioUnitarioCentimos, 800);
      expect(linea.subtotalCentimos, 9600);
      expect(linea.disponible, 1000);
      expect(resumen.unidades, 12);
      expect(resumen.totalCentimos, 9600);
      expect(resumen.tieneProblemas, isFalse);
      expect(resumen.vacio, isFalse);
    });

    test('usa el precio de la lista de la bodega', () {
      final catalogo = catalogoCon(
        [
          producto(
            'p1',
            presentaciones: [
              presentacion('p1-u', productoId: 'p1', precioBase: 1000),
            ],
          ),
        ],
        preciosLista: const {'p1-u': 900},
      );

      final resumen = resumirCarrito(catalogo, carritoCon({'p1-u': 2}));

      expect(resumen.lineas.single.precioUnitarioCentimos, 900);
      expect(resumen.totalCentimos, 1800);
    });

    test('carrito vacío: sin líneas', () {
      final resumen = resumirCarrito(catalogoCon([]), const Carrito.vacio());
      expect(resumen.vacio, isTrue);
      expect(resumen.unidades, 0);
      expect(resumen.totalCentimos, 0);
    });

    test(
      'presentación ausente: noDisponible, subtotal 0 y fuera de unidades',
      () {
        final catalogo = catalogoCon([
          producto(
            'p1',
            presentaciones: [presentacion('p1-u', productoId: 'p1')],
          ),
        ]);

        final resumen = resumirCarrito(
          catalogo,
          carritoCon({'p1-u': 2, 'fantasma': 3}),
        );

        final fantasma = resumen.lineas.firstWhere(
          (l) => l.presentacionId == 'fantasma',
        );
        expect(fantasma.problema, ProblemaLinea.noDisponible);
        expect(fantasma.producto, isNull);
        expect(fantasma.presentacion, isNull);
        expect(fantasma.disponible, 0);
        expect(fantasma.precioUnitarioCentimos, 0);
        expect(fantasma.subtotalCentimos, 0);
        expect(resumen.unidades, 2);
        expect(resumen.totalCentimos, 2 * 6290);
        expect(resumen.tieneProblemas, isTrue);
        // Las no disponibles van al final.
        expect(resumen.lineas.last.presentacionId, 'fantasma');
      },
    );

    test('producto inactivo: noDisponible', () {
      final catalogo = catalogoCon([
        producto(
          'p1',
          activo: false,
          presentaciones: [presentacion('p1-u', productoId: 'p1')],
        ),
      ]);

      final resumen = resumirCarrito(catalogo, carritoCon({'p1-u': 1}));

      expect(resumen.lineas.single.problema, ProblemaLinea.noDisponible);
    });

    test('presentación inactiva y categoría inactiva: noDisponible', () {
      final catalogo = catalogoCon(
        [
          producto(
            'p1',
            presentaciones: [
              presentacion('p1-u', productoId: 'p1', activo: false),
            ],
          ),
          producto(
            'p2',
            categoriaId: 'c2',
            presentaciones: [presentacion('p2-u', productoId: 'p2')],
          ),
        ],
        categorias: [categoria('c1'), categoria('c2', activo: false)],
      );
      // `Catalogo.desde` descarta las categorías inactivas.
      final armado = Catalogo.desde(
        distribuidorId: 'd1',
        clienteNegocioId: 'cn-d1',
        categorias: [categoria('c1'), categoria('c2', activo: false)],
        productos: catalogo.productos,
        preciosLista: const [],
      );

      final resumen = resumirCarrito(
        armado,
        carritoCon({'p1-u': 1, 'p2-u': 1}),
      );

      expect(
        resumen.lineas.map((l) => l.problema),
        everyElement(ProblemaLinea.noDisponible),
      );
    });

    test('producto sin categoría sigue en el catálogo', () {
      final catalogo = catalogoCon([
        producto(
          'p1',
          categoriaId: null,
          presentaciones: [presentacion('p1-u', productoId: 'p1')],
        ),
      ]);

      final resumen = resumirCarrito(catalogo, carritoCon({'p1-u': 1}));

      expect(resumen.lineas.single.problema, isNull);
    });

    test('cantidad 8 con disponible 5: excedeStock, subtotal con 8', () {
      final catalogo = catalogoCon([
        producto(
          'p1',
          stockFisico: 5,
          presentaciones: [
            presentacion('p1-u', productoId: 'p1', precioBase: 1000),
          ],
        ),
      ]);

      final resumen = resumirCarrito(catalogo, carritoCon({'p1-u': 8}));

      final linea = resumen.lineas.single;
      expect(linea.problema, ProblemaLinea.excedeStock);
      expect(linea.disponible, 5);
      expect(linea.subtotalCentimos, 8000);
      expect(resumen.unidades, 8);
      expect(resumen.tieneProblemas, isTrue);
    });

    test('sin stock (disponible 0): excedeStock', () {
      final catalogo = catalogoCon([
        producto(
          'p1',
          stockFisico: 0,
          presentaciones: [presentacion('p1-u', productoId: 'p1')],
        ),
      ]);

      final resumen = resumirCarrito(catalogo, carritoCon({'p1-u': 1}));

      expect(resumen.lineas.single.problema, ProblemaLinea.excedeStock);
      expect(resumen.lineas.single.disponible, 0);
    });

    test('cantidad igual al disponible no es problema', () {
      final catalogo = catalogoCon([
        producto(
          'p1',
          stockFisico: 5,
          presentaciones: [presentacion('p1-u', productoId: 'p1')],
        ),
      ]);

      final resumen = resumirCarrito(catalogo, carritoCon({'p1-u': 5}));

      expect(resumen.lineas.single.problema, isNull);
    });

    test('dos presentaciones del mismo producto que juntas exceden el stock '
        'quedan marcadas', () {
      // 120 unidades base: 6 cajas de 12 (72) + 60 sueltas = 132 > 120.
      final catalogo = catalogoCon([
        producto(
          'p1',
          stockFisico: 120,
          presentaciones: [
            presentacion(
              'p1-caja',
              productoId: 'p1',
              nombre: 'Caja',
              factor: 12,
            ),
            presentacion('p1-unidad', productoId: 'p1', nombre: 'Unidad'),
          ],
        ),
      ]);

      final resumen = resumirCarrito(
        catalogo,
        carritoCon({'p1-caja': 6, 'p1-unidad': 60}),
      );

      expect(
        resumen.lineas.map((l) => l.problema),
        everyElement(ProblemaLinea.excedeStock),
      );
      final caja = resumen.lineas.firstWhere(
        (l) => l.presentacionId == 'p1-caja',
      );
      expect(caja.disponible, 5);
    });

    test('dos presentaciones que caben juntas no tienen problema', () {
      final catalogo = catalogoCon([
        producto(
          'p1',
          stockFisico: 120,
          presentaciones: [
            presentacion(
              'p1-caja',
              productoId: 'p1',
              nombre: 'Caja',
              factor: 12,
            ),
            presentacion('p1-unidad', productoId: 'p1', nombre: 'Unidad'),
          ],
        ),
      ]);

      final resumen = resumirCarrito(
        catalogo,
        carritoCon({'p1-caja': 5, 'p1-unidad': 60}),
      );

      expect(resumen.tieneProblemas, isFalse);
    });

    test('orden: por nombre de producto, sin importar tildes, y luego por '
        'presentación', () {
      final catalogo = catalogoCon([
        producto(
          'pz',
          nombre: 'Zumo',
          presentaciones: [presentacion('z-u', productoId: 'pz')],
        ),
        producto(
          'pa',
          nombre: 'Árbol',
          presentaciones: [
            presentacion('a-b', productoId: 'pa', nombre: 'Botella'),
            presentacion('a-a', productoId: 'pa', nombre: 'Aro'),
          ],
        ),
        producto(
          'pb',
          nombre: 'Bebida',
          presentaciones: [presentacion('b-u', productoId: 'pb')],
        ),
      ]);

      final resumen = resumirCarrito(
        catalogo,
        carritoCon({'z-u': 1, 'a-b': 1, 'b-u': 1, 'a-a': 1}),
      );

      expect(resumen.lineas.map((l) => l.presentacionId), [
        'a-a',
        'a-b',
        'b-u',
        'z-u',
      ]);
    });
  });
}
