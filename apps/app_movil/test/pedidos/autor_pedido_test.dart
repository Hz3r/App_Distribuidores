import 'package:app_movil/src/config/rutas.dart';
import 'package:app_movil/src/features/pedidos/domain/autor_pedido.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

import '../catalogo/montar_cliente.dart';
import '../soporte/dobles_cliente.dart';
import '../soporte/fabricas_cliente.dart';
import 'fabricas_linea_tiempo.dart';

void main() {
  // La persona de las pruebas es "p1".
  final yo = usuarioDePrueba('p1', nombre: 'José Ramírez');
  final ana = usuarioDePrueba('p2', nombre: ' Ana Torres ');
  final sinNombre = usuarioDePrueba('p3', nombre: '');
  final bodega = [yo, ana, sinNombre];

  AutorPedido? autor(String? creadoPor, {List<UsuarioNegocio>? usuarios}) =>
      autorDePedido(
        creadoPor: creadoPor,
        miPerfilId: 'p1',
        usuarios: usuarios ?? bodega,
      );

  group('autorDePedido', () {
    test('distingue a quien mira, a un compañero y al distribuidor', () {
      expect(autor('p1'), (tipo: TipoAutor.yo, nombre: ''));
      expect(autor('p2'), (tipo: TipoAutor.companero, nombre: 'Ana Torres'));
      expect(autor('admin-1'), (tipo: TipoAutor.distribuidor, nombre: ''));
    });

    test('no dice nada si no se sabe', () {
      // El pedido no guarda autor.
      expect(autor(null), isNull);
      // La lista de personas no llegó.
      expect(
        autorDePedido(creadoPor: 'p2', miPerfilId: 'p1', usuarios: null),
        isNull,
      );
      // Sin sesión.
      expect(
        autorDePedido(creadoPor: 'p2', miPerfilId: null, usuarios: bodega),
        isNull,
      );
      // La lista no es la de la bodega de quien mira: no se adivina.
      expect(autor('admin-1', usuarios: [ana]), isNull);
      expect(autor('admin-1', usuarios: const []), isNull);
    });

    test('los textos del detalle y de la lista', () {
      expect(autorEnDetalle(autor('p1')!), 'Pedido por ti');
      expect(autorEnDetalle(autor('p2')!), 'Pedido por Ana Torres');
      expect(
        autorEnDetalle(autor('p3')!),
        'Pedido por otra persona de tu negocio',
      );
      expect(autorEnDetalle(autor('admin-1')!), 'Pedido por tu distribuidor');

      // En la lista solo se avisa lo que hizo otro.
      expect(autorEnLista(autor('p1')!), isNull);
      expect(autorEnLista(autor('p2')!), 'Por Ana Torres');
      expect(autorEnLista(autor('p3')!), 'Por otra persona de tu negocio');
      expect(autorEnLista(autor('admin-1')!), 'Por tu distribuidor');
    });
  });

  group('en las pantallas', () {
    Pedido pedidoDe(String id, int numero, String? creadoPor) =>
        pedidoConEventos(
          id: id,
          numero: numero,
          items: [itemPedido('p1-caja', cantidad: 2)],
          eventos: [
            evento(
              EstadoPedido.recibido,
              creadoEn: DateTime.utc(2026, 11, 26, 14, 24),
            ),
          ],
        ).copyWith(creadoPor: creadoPor);

    testWidgets('el detalle dice quién hizo el pedido', (tester) async {
      for (final (creadoPor, texto) in [
        ('p2', 'Pedido por Ana Torres'),
        ('p1', 'Pedido por ti'),
        ('admin-1', 'Pedido por tu distribuidor'),
      ]) {
        await montarCliente(
          tester,
          repositorio: CatalogoRepositorioFijo(catalogoDePrueba()),
          pedidosCreados: PedidosRepositorioFijo(
            pedido: pedidoDe('ped-1', 1043, creadoPor),
          ),
          usuarios: UsuariosNegocioRepositorioFijo(bodega),
          ubicacion: AppRutas.detallePedido('ped-1'),
        );

        expect(find.text(texto), findsOneWidget, reason: creadoPor);
      }
    });

    testWidgets('si no se sabe quién fue, el detalle no dice nada', (
      tester,
    ) async {
      // Sin autor guardado.
      await montarCliente(
        tester,
        repositorio: CatalogoRepositorioFijo(catalogoDePrueba()),
        pedidosCreados: PedidosRepositorioFijo(
          pedido: pedidoDe('ped-1', 1043, null),
        ),
        usuarios: UsuariosNegocioRepositorioFijo(bodega),
        ubicacion: AppRutas.detallePedido('ped-1'),
      );
      expect(find.textContaining('Pedido por'), findsNothing);

      // No se pudieron leer las personas de la bodega.
      await montarCliente(
        tester,
        repositorio: CatalogoRepositorioFijo(catalogoDePrueba()),
        pedidosCreados: PedidosRepositorioFijo(
          pedido: pedidoDe('ped-1', 1043, 'p2'),
        ),
        usuarios: UsuariosNegocioRepositorioFijo()
          ..error = Exception('sin red'),
        ubicacion: AppRutas.detallePedido('ped-1'),
      );
      expect(find.textContaining('Pedido por'), findsNothing);
      expect(find.text('Pedido #1043'), findsOneWidget);
    });

    testWidgets('la lista avisa solo los pedidos que hizo otra persona', (
      tester,
    ) async {
      final pedidos = PedidosRepositorioFijo()
        ..listado = [
          pedidoDe('ped-3', 1045, 'admin-1'),
          pedidoDe('ped-2', 1044, 'p2'),
          pedidoDe('ped-1', 1043, 'p1'),
        ];
      final usuarios = UsuariosNegocioRepositorioFijo(bodega);
      await montarCliente(
        tester,
        repositorio: CatalogoRepositorioFijo(catalogoDePrueba()),
        pedidosCreados: pedidos,
        usuarios: usuarios,
        ubicacion: AppRutas.pedidos,
      );

      expect(find.textContaining('· Por tu distribuidor'), findsOneWidget);
      expect(find.textContaining('· Por Ana Torres'), findsOneWidget);
      // El propio no lleva autor: solo su fecha.
      expect(find.textContaining('· Por'), findsNWidgets(2));
      // Una sola lectura de las personas para toda la lista.
      expect(usuarios.lecturas, hasLength(1));
    });
  });
}
