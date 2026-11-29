import 'package:app_movil/src/features/carrito/domain/carrito.dart';
import 'package:app_movil/src/features/catalogo/domain/catalogo.dart';
import 'package:app_movil/src/features/pedidos/domain/repetir.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

import '../catalogo/fabricas.dart';
import 'fabricas_linea_tiempo.dart';

Catalogo catalogoCon(List<Producto> productos) => Catalogo(
  distribuidorId: 'd1',
  clienteNegocioId: 'cn-d1',
  categorias: [categoria('c1')],
  productos: productos,
  preciosLista: const {},
);

/// Un producto "pN" con una presentación "pN-u" de factor 1 y [stock].
Producto simple(String id, {int stock = 100}) => producto(
  id,
  stockFisico: stock,
  presentaciones: [presentacion('$id-u', productoId: id)],
);

Pedido pedidoCon(List<PedidoItem> items) => pedidoConEventos(items: items);

void main() {
  test('todo entra: se suma al carrito y se cuenta agregado', () {
    final r = repetirPedido(
      pedido: pedidoCon([
        itemPedido('p1-u', cantidad: 3),
        itemPedido('p2-u', cantidad: 2),
      ]),
      catalogo: catalogoCon([simple('p1'), simple('p2')]),
      carrito: const Carrito.vacio(),
    );

    expect(r.carrito.cantidades, {'p1-u': 3, 'p2-u': 2});
    expect((r.agregados, r.ajustados, r.noDisponibles), (2, 0, 0));
  });

  test('una presentación fuera del catálogo no está disponible', () {
    final r = repetirPedido(
      pedido: pedidoCon([
        itemPedido('p1-u', cantidad: 3),
        itemPedido('vieja', cantidad: 2),
      ]),
      catalogo: catalogoCon([simple('p1')]),
      carrito: const Carrito.vacio(),
    );

    expect(r.carrito.cantidades, {'p1-u': 3});
    expect((r.agregados, r.ajustados, r.noDisponibles), (1, 0, 1));
  });

  test('un producto o una presentación inactivos no están disponibles', () {
    final r = repetirPedido(
      pedido: pedidoCon([
        itemPedido('p1-u', cantidad: 1),
        itemPedido('p2-u', cantidad: 1),
      ]),
      catalogo: catalogoCon([
        producto(
          'p1',
          activo: false,
          presentaciones: [presentacion('p1-u', productoId: 'p1')],
        ),
        producto(
          'p2',
          presentaciones: [
            presentacion('p2-u', productoId: 'p2', activo: false),
          ],
        ),
      ]),
      carrito: const Carrito.vacio(),
    );

    expect(r.carrito.lineas, 0);
    expect((r.agregados, r.ajustados, r.noDisponibles), (0, 0, 2));
  });

  test('un producto de una categoría inactiva no está disponible', () {
    final r = repetirPedido(
      pedido: pedidoCon([itemPedido('p1-u', cantidad: 1)]),
      catalogo: catalogoCon([
        producto(
          'p1',
          categoriaId: 'c-inactiva',
          presentaciones: [presentacion('p1-u', productoId: 'p1')],
        ),
      ]),
      carrito: const Carrito.vacio(),
    );

    expect((r.agregados, r.ajustados, r.noDisponibles), (0, 0, 1));
  });

  test('un pedido de 10 con 4 disponibles entra 4 y cuenta como ajustado', () {
    final r = repetirPedido(
      pedido: pedidoCon([itemPedido('p1-u', cantidad: 10)]),
      catalogo: catalogoCon([simple('p1', stock: 4)]),
      carrito: const Carrito.vacio(),
    );

    expect(r.carrito.cantidades, {'p1-u': 4});
    expect((r.agregados, r.ajustados, r.noDisponibles), (0, 1, 0));
  });

  test('el carrito previo conserva sus líneas y limita lo que entra', () {
    final previo = const Carrito.vacio()
        .agregar('p1-u', 3, disponible: 5)
        .agregar('p9-u', 2, disponible: 5);
    final r = repetirPedido(
      pedido: pedidoCon([itemPedido('p1-u', cantidad: 4)]),
      catalogo: catalogoCon([simple('p1', stock: 5), simple('p9')]),
      carrito: previo,
    );

    // Hay 5 y ya había 3: solo entran 2 de los 4.
    expect(r.carrito.cantidades, {'p1-u': 5, 'p9-u': 2});
    expect((r.agregados, r.ajustados, r.noDisponibles), (0, 1, 0));
  });

  test('si el carrito ya tiene todo el stock, no entra nada', () {
    final previo = const Carrito.vacio().agregar('p1-u', 5, disponible: 5);
    final r = repetirPedido(
      pedido: pedidoCon([itemPedido('p1-u', cantidad: 2)]),
      catalogo: catalogoCon([simple('p1', stock: 5)]),
      carrito: previo,
    );

    expect(r.carrito, previo);
    expect((r.agregados, r.ajustados, r.noDisponibles), (0, 0, 1));
  });

  test('dos items del mismo producto comparten el stock', () {
    final catalogo = catalogoCon([
      producto(
        'p1',
        stockFisico: 10,
        presentaciones: [
          presentacion('p1-u', productoId: 'p1'),
          presentacion('p1-caja', productoId: 'p1', factor: 6),
        ],
      ),
    ]);
    final r = repetirPedido(
      pedido: pedidoCon([
        itemPedido('p1-caja', cantidad: 1), // 6 de 10
        itemPedido('p1-u', cantidad: 7), // quedan 4
      ]),
      catalogo: catalogo,
      carrito: const Carrito.vacio(),
    );

    expect(r.carrito.cantidades, {'p1-caja': 1, 'p1-u': 4});
    expect((r.agregados, r.ajustados, r.noDisponibles), (1, 1, 0));
  });

  test('el mismo item dos veces suma sus cantidades', () {
    final r = repetirPedido(
      pedido: pedidoCon([
        itemPedido('p1-u', cantidad: 2),
        itemPedido('p1-u', cantidad: 3),
      ]),
      catalogo: catalogoCon([simple('p1')]),
      carrito: const Carrito.vacio(),
    );

    expect(r.carrito.cantidades, {'p1-u': 5});
  });

  test('un pedido sin items no agrega nada', () {
    final r = repetirPedido(
      pedido: pedidoCon(const []),
      catalogo: catalogoCon([simple('p1')]),
      carrito: const Carrito.vacio(),
    );

    expect((r.agregados, r.ajustados, r.noDisponibles), (0, 0, 0));
  });

  group('mensajeRepetir', () {
    ResultadoRepetir r(int a, int j, int n) => (
      carrito: const Carrito.vacio(),
      agregados: a,
      ajustados: j,
      noDisponibles: n,
    );

    test('singular y plural', () {
      expect(mensajeRepetir(r(1, 0, 0)), 'Se agregó 1 producto.');
      expect(mensajeRepetir(r(3, 0, 0)), 'Se agregaron 3 productos.');
    });

    test('con ajustados y no disponibles, sin las partes en cero', () {
      // Los ajustados también entraron (con menos unidades): cuentan en N.
      expect(
        mensajeRepetir(r(3, 2, 1)),
        'Se agregaron 5 productos. 2 se ajustaron por stock. '
        '1 ya no está disponible.',
      );
      expect(
        mensajeRepetir(r(2, 0, 4)),
        'Se agregaron 2 productos. 4 ya no están disponibles.',
      );
      expect(
        mensajeRepetir(r(2, 1, 0)),
        'Se agregaron 3 productos. 1 se ajustó por stock.',
      );
    });

    test('en plural, ajustados y no disponibles concuerdan', () {
      expect(
        mensajeRepetir(r(1, 3, 2)),
        'Se agregaron 4 productos. 3 se ajustaron por stock. '
        '2 ya no están disponibles.',
      );
      expect(
        mensajeRepetir(r(1, 1, 1)),
        'Se agregaron 2 productos. 1 se ajustó por stock. '
        '1 ya no está disponible.',
      );
    });

    test('solo ajustados también es agregar', () {
      expect(
        mensajeRepetir(r(0, 1, 0)),
        'Se agregó 1 producto. 1 se ajustó por stock.',
      );
    });

    test('nada disponible', () {
      expect(
        mensajeRepetir(r(0, 0, 3)),
        'Ningún producto de este pedido está disponible ahora.',
      );
      expect(
        mensajeRepetir(r(0, 0, 0)),
        'Ningún producto de este pedido está disponible ahora.',
      );
    });
  });
}
