import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:panel_web/src/features/clientes/presentation/clientes_providers.dart';
import 'package:panel_web/src/features/pedidos/domain/flujo_pedido.dart';
import 'package:panel_web/src/features/pedidos/domain/pedidos_en_vivo.dart';
import 'package:panel_web/src/features/pedidos/presentation/pedidos_providers.dart';
import 'package:panel_web/src/features/productos/presentation/catalogo_providers.dart';
import 'package:panel_web/src/features/sesion/domain/acceso.dart';
import 'package:panel_web/src/features/sesion/presentation/control_acceso.dart';

import '../soporte/dobles.dart';
import '../soporte/dobles_clientes.dart';
import '../soporte/dobles_en_vivo.dart';
import '../soporte/dobles_pedidos.dart';

void main() {
  group('pedidoNuevoDesde', () {
    test('lee la fila que manda Realtime', () {
      final nuevo = pedidoNuevoDesde({
        'id': 'x',
        'numero': 1045,
        'cliente_id': 'c1',
        'creado_por': 'p9',
        'estado': 'recibido',
        'total_centimos': 7268,
        'despacho': 'recojo',
      });

      expect(nuevo?.id, 'x');
      expect(nuevo?.numero, 1045);
      expect(nuevo?.clienteId, 'c1');
      expect(nuevo?.creadoPor, 'p9');
      expect(nuevo?.totalCentimos, 7268);
      expect(nuevo?.despacho, DespachoPedido.recojo);
    });

    test('el total y el despacho son opcionales', () {
      final nuevo = pedidoNuevoDesde({
        'id': 'x',
        'numero': 1,
        'cliente_id': 'c1',
        'despacho': 'otro',
      });

      expect(nuevo?.totalCentimos, isNull);
      expect(nuevo?.despacho, isNull);
    });

    test('sin lo mínimo no hay evento', () {
      expect(pedidoNuevoDesde({'id': 'x', 'numero': 1}), isNull);
      expect(pedidoNuevoDesde(const {}), isNull);
    });

    test('dos avisos del mismo pedido son el mismo aviso', () {
      expect(
        const PedidoNuevo(id: 'x', numero: 1, clienteId: 'c1'),
        const PedidoNuevo(id: 'x', numero: 1, clienteId: 'c1', creadoPor: 'p'),
      );
    });
  });

  test('tituloConPendientes pone los pendientes delante', () {
    expect(tituloConPendientes('Panel', 0), 'Panel');
    expect(tituloConPendientes('Panel', 3), '(3) Panel');
  });

  group('PedidosEnVivo', () {
    late AvisosDoble avisos;
    late PedidosDoble pedidos;
    late ProviderContainer contenedor;

    void crear({Acceso? acceso}) {
      avisos = AvisosDoble();
      pedidos = PedidosDoble(pedidos: [pedido('a', numero: 1043)]);
      contenedor = ProviderContainer(
        overrides: [
          controlAccesoProvider.overrideWith(
            () => ControlAccesoFalso(acceso ?? accesoCon(membresia('d1'))),
          ),
          avisosPedidosProvider.overrideWithValue(avisos),
          pedidosRepositorioProvider.overrideWithValue(pedidos),
          clientesRepositorioProvider.overrideWithValue(ClientesDoble()),
          catalogoRepositorioProvider.overrideWithValue(CatalogoDoble()),
        ],
      );
      addTearDown(contenedor.dispose);
      // Como el marco del panel: escucha mientras hay sesión.
      contenedor.listen(pedidosEnVivoProvider, (_, _) {});
    }

    /// Mantiene viva la lista de "Por confirmar", como la pantalla.
    Future<void> mirarLista() async {
      contenedor.listen(
        paginasPedidosProvider(GrupoPedidos.porConfirmar, ''),
        (_, _) {},
      );
      await contenedor.read(
        paginasPedidosProvider(GrupoPedidos.porConfirmar, '').future,
      );
    }

    Future<void> esperar() => Future<void>.delayed(Duration.zero);

    EstadoEnVivo estado() => contenedor.read(pedidosEnVivoProvider);

    test(
      'escucha al distribuidor activo y sigue el estado de la conexión',
      () async {
        crear();
        expect(estado().conexion, ConexionPedidos.conectando);
        expect(avisos.escuchados, ['d1']);

        avisos.emitir(const ConexionEnVivo(conectada: true));
        await esperar();
        expect(estado().conexion, ConexionPedidos.conectada);

        avisos.emitir(const ConexionEnVivo(conectada: false));
        await esperar();
        expect(estado().conexion, ConexionPedidos.desconectada);
      },
    );

    test('sin distribuidor activo no escucha', () {
      crear(acceso: const SinSesion());

      expect(estado().conexion, ConexionPedidos.inactiva);
      expect(avisos.escuchados, isEmpty);
    });

    test(
      'un pedido de otra persona refresca la lista y queda para avisar',
      () async {
        crear();
        await mirarLista();
        final antes = pedidos.lecturas;

        pedidos.pedidos = [pedido('n', numero: 1044), ...pedidos.pedidos];
        avisos.emitir(
          const PedidoNuevo(
            id: 'n',
            numero: 1044,
            clienteId: 'c1',
            creadoPor: 'otra',
          ),
        );
        await esperar();
        final lista = await contenedor.read(
          paginasPedidosProvider(GrupoPedidos.porConfirmar, '').future,
        );

        expect(estado().ultimoNuevo?.numero, 1044);
        expect(pedidos.lecturas, greaterThan(antes));
        expect(lista.pedidos.map((p) => p.numero), [1044, 1043]);
      },
    );

    test('el pedido que registró la misma persona no se avisa', () async {
      crear();
      await mirarLista();

      avisos.emitir(
        const PedidoNuevo(
          id: 'n',
          numero: 1044,
          clienteId: 'c1',
          creadoPor: 'p1',
        ),
      );
      await esperar();

      expect(estado().ultimoNuevo, isNull);
    });

    test('un cambio refresca la lista y el detalle de ese pedido', () async {
      crear();
      await mirarLista();
      contenedor.listen(detallePedidoProvider('a'), (_, _) {});
      expect(
        (await contenedor.read(detallePedidoProvider('a').future))?.estado,
        EstadoPedido.recibido,
      );

      pedidos.pedidos = [
        pedido('a', numero: 1043, estado: EstadoPedido.confirmado),
      ];
      avisos.emitir(const PedidoCambiado('a'));
      await esperar();

      expect(
        (await contenedor.read(detallePedidoProvider('a').future))?.estado,
        EstadoPedido.confirmado,
      );
      final lista = await contenedor.read(
        paginasPedidosProvider(GrupoPedidos.porConfirmar, '').future,
      );
      expect(lista.pedidos, isEmpty);
    });

    test(
      'al volver la conexión, relee por si algo cambió mientras tanto',
      () async {
        crear();
        await mirarLista();
        avisos.emitir(const ConexionEnVivo(conectada: true));
        await esperar();
        final conectado = pedidos.lecturas;

        avisos.emitir(const ConexionEnVivo(conectada: false));
        await esperar();
        expect(pedidos.lecturas, conectado);

        avisos.emitir(const ConexionEnVivo(conectada: true));
        await esperar();
        await contenedor.read(
          paginasPedidosProvider(GrupoPedidos.porConfirmar, '').future,
        );
        expect(pedidos.lecturas, greaterThan(conectado));
      },
    );
  });

  group('PaginasPedidos', () {
    test('cargarMas suma la siguiente tanda sin repetir y recuerda cuántos '
        'había al refrescar', () async {
      final muchos = PedidosDoble(
        pedidos: [for (var i = 0; i < 70; i++) pedido('p$i', numero: 2000 - i)],
      );
      final contenedor = ProviderContainer(
        overrides: [
          controlAccesoProvider.overrideWith(
            () => ControlAccesoFalso(accesoCon(membresia('d1'))),
          ),
          pedidosRepositorioProvider.overrideWithValue(muchos),
          clientesRepositorioProvider.overrideWithValue(ClientesDoble()),
        ],
      );
      addTearDown(contenedor.dispose);
      final proveedor = paginasPedidosProvider(GrupoPedidos.porConfirmar, '');
      contenedor.listen(proveedor, (_, _) {});

      final primera = await contenedor.read(proveedor.future);
      expect(primera.pedidos, hasLength(50));
      expect(primera.hayMas, isTrue);

      await contenedor.read(proveedor.notifier).cargarMas();
      final todas = contenedor.read(proveedor).value!;
      expect(todas.pedidos, hasLength(70));
      expect(todas.pedidos.map((p) => p.id).toSet(), hasLength(70));
      expect(todas.hayMas, isFalse);

      contenedor.invalidate(proveedor);
      final refrescada = await contenedor.read(proveedor.future);
      expect(refrescada.pedidos, hasLength(70));
      expect(muchos.paginas, [
        'porConfirmar 0+50 -',
        'porConfirmar 50+50 -',
        'porConfirmar 0+70 -',
      ]);
    });

    test(
      'si falla la siguiente tanda, conserva lo cargado y lo dice',
      () async {
        final muchos = PedidosDoble(
          pedidos: [
            for (var i = 0; i < 60; i++) pedido('p$i', numero: 2000 - i),
          ],
        );
        final contenedor = ProviderContainer(
          overrides: [
            controlAccesoProvider.overrideWith(
              () => ControlAccesoFalso(accesoCon(membresia('d1'))),
            ),
            pedidosRepositorioProvider.overrideWithValue(muchos),
            clientesRepositorioProvider.overrideWithValue(ClientesDoble()),
          ],
        );
        addTearDown(contenedor.dispose);
        final proveedor = paginasPedidosProvider(GrupoPedidos.porConfirmar, '');
        contenedor.listen(proveedor, (_, _) {});
        await contenedor.read(proveedor.future);

        muchos.fallarEn = 'listarPagina';
        await contenedor.read(proveedor.notifier).cargarMas();

        final lista = contenedor.read(proveedor).value!;
        expect(lista.pedidos, hasLength(50));
        expect(lista.falloAlCargarMas, isTrue);
        expect(lista.hayMas, isTrue);
      },
    );
  });
}
