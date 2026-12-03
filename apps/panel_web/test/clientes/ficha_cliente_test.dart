import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:panel_web/src/features/clientes/presentation/clientes_screen.dart';
import 'package:panel_web/src/features/clientes/presentation/ficha_cliente_screen.dart';
import 'package:panel_web/src/features/pedidos/domain/flujo_pedido.dart';
import 'package:panel_web/src/features/pedidos/presentation/pedidos_providers.dart';

import '../soporte/dobles_clientes.dart';
import '../soporte/dobles_pedidos.dart';
import '../soporte/montar.dart';
import '../soporte/hora_lima.dart';

/// ahoraDePrueba es el 25 nov 2026: el 23 ya pasó, el 5 dic no.
final vencido = DateTime(2026, 11, 23);
final porVencer = DateTime(2026, 12, 5);

ClientesDoble clientesDemo() => ClientesDoble(
  clientes: [
    cliente(
      'c1',
      nombre: 'Bodega El Roble',
      documento: '20601234567',
      telefono: '987654321',
      direccion: 'Av. Los Olivos 123',
      limiteCentimos: 50000,
      plazoDias: 15,
    ),
    cliente('c2', nombre: 'Licorería La Esquina'),
    cliente('c3', nombre: 'Minimarket Sol'),
  ],
);

/// Los clientes de [clientesDemo]; Bodega El Roble pide además a dos
/// direcciones que registró en la app.
ClientesDoble clientesConDirecciones() => clientesDemo()
  ..direcciones = {
    'c1': [
      direccionEntrega(
        'dir1',
        clienteId: 'c1',
        etiqueta: 'Almacén',
        direccion: 'Jr. Unión 456',
        referencia: 'Portón verde',
      ),
      direccionEntrega(
        'dir2',
        clienteId: 'c1',
        etiqueta: 'Local 2',
        direccion: 'Av. Grau 890',
      ),
    ],
  };

PedidosDoble pedidosDemo() => PedidosDoble(
  pedidos: [
    // Bodega El Roble: debe S/ 300 a crédito, de los que S/ 120 vencieron.
    pedido(
      'a',
      numero: 1045,
      clienteId: 'c1',
      estado: EstadoPedido.entregado,
      condicion: CondicionPago.credito,
      total: 18000,
      venceEn: porVencer,
    ),
    pedido(
      'b',
      numero: 1040,
      clienteId: 'c1',
      estado: EstadoPedido.entregado,
      condicion: CondicionPago.credito,
      total: 16000,
      saldo: 12000,
      venceEn: vencido,
      creadoEn: enLima(2026, 11, 2, 9),
    ),
    pedido(
      'c',
      numero: 1030,
      clienteId: 'c1',
      estado: EstadoPedido.cancelado,
      total: 9900,
      creadoEn: enLima(2026, 10, 20, 9),
    ),
    // La Esquina: debe S/ 50 al contado.
    pedido('d', numero: 1046, clienteId: 'c2', total: 5000),
    // Minimarket Sol: no debe nada.
    pedido(
      'e',
      numero: 1044,
      clienteId: 'c3',
      estado: EstadoPedido.entregado,
      total: 3000,
      saldo: 0,
    ),
  ],
  pagos: {
    'b': [
      pago('p1', pedidoId: 'b', monto: 4000),
      pago(
        'p2',
        pedidoId: 'b',
        monto: 1500,
        metodo: MetodoPago.billeteraDigital,
        anulado: true,
      ),
    ],
  },
);

void main() {
  group('lista de clientes', () {
    testWidgets('muestra cuánto debe cada uno y marca lo vencido', (
      tester,
    ) async {
      await montarSeccion(
        tester,
        const ClientesScreen(),
        clientes: clientesDemo(),
        pedidos: pedidosDemo(),
      );

      expect(find.text('DEBE'), findsOneWidget);
      expect(find.text('S/ 300.00'), findsOneWidget);
      expect(find.text('Vencido S/ 120.00'), findsOneWidget);
      // La Esquina: lo que debe y lo que compró este año.
      expect(find.text('S/ 50.00'), findsNWidgets(2));
      // Minimarket Sol no debe: guion.
      expect(find.text('—'), findsOneWidget);
    });

    testWidgets('el filtro deja solo a los que tienen deuda vencida', (
      tester,
    ) async {
      await montarSeccion(
        tester,
        const ClientesScreen(),
        clientes: clientesDemo(),
        pedidos: pedidosDemo(),
      );

      await tester.tap(find.text('Con deuda vencida (1)'));
      await tester.pumpAndSettle();

      expect(find.text('Bodega El Roble'), findsOneWidget);
      expect(find.text('Licorería La Esquina'), findsNothing);
      expect(find.text('Minimarket Sol'), findsNothing);

      await tester.tap(find.text('Con deuda vencida (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Minimarket Sol'), findsOneWidget);
    });
  });

  group('ficha del cliente', () {
    Future<PedidosDoble> montar(
      WidgetTester tester, {
      String clienteId = 'c1',
      PedidosDoble? pedidos,
      ClientesDoble? clientes,
      RolMembresia rol = RolMembresia.admin,
    }) async {
      final doble = pedidos ?? pedidosDemo();
      await montarSeccion(
        tester,
        FichaClienteScreen(clienteId: clienteId),
        clientes: clientes ?? clientesDemo(),
        pedidos: doble,
        rol: rol,
        tamano: const Size(1440, 1400),
      );
      return doble;
    }

    testWidgets('resume compras, deuda y crédito', (tester) async {
      await montar(tester);

      expect(find.text('Bodega El Roble'), findsOneWidget);
      expect(find.text('RUC 20601234567 · Cel. 987654321'), findsOneWidget);
      // Compras del año: 180 + 160; el cancelado no cuenta. El monto sale
      // en el indicador, en la barra de noviembre y en su único producto.
      expect(find.text('Compras en 2026'), findsOneWidget);
      expect(find.text('S/ 340.00'), findsNWidgets(3));
      expect(find.text('Sin compras en 2025 para comparar.'), findsOneWidget);
      expect(find.text('Pedidos en 2026'), findsOneWidget);
      // Del 2 al 25 de noviembre, dos pedidos.
      expect(find.text('1 cada 23 días aprox.'), findsOneWidget);
      expect(find.text('S/ 170.00'), findsOneWidget);
      expect(find.text('Hoy'), findsOneWidget);
      expect(find.text('#1045 · Entregado'), findsOneWidget);
      // Por cobrar 180 + 120, con 120 vencidos.
      expect(find.text('S/ 300.00'), findsOneWidget);
      expect(find.text('Vencido S/ 120.00.'), findsOneWidget);
      // Crédito: usó 300 de 500.
      expect(find.text('S/ 200.00'), findsOneWidget);
      expect(
        find.text('Usó S/ 300.00 de S/ 500.00 · paga en 15 días.'),
        findsOneWidget,
      );
      expect(find.text('Av. Los Olivos 123'), findsOneWidget);
    });

    testWidgets('lista sus pedidos con su estado, cobro y vencimiento', (
      tester,
    ) async {
      await montar(tester);

      expect(find.text('3 pedidos'), findsOneWidget);
      expect(find.text('#1045'), findsOneWidget);
      expect(find.text('#1040'), findsOneWidget);
      expect(find.text('#1030'), findsOneWidget);
      expect(find.text('Vence el 5 dic 2026'), findsOneWidget);
      expect(find.text('Venció el 23 nov 2026'), findsOneWidget);
      expect(find.text('Cancelado'), findsOneWidget);
    });

    testWidgets('lista sus pagos y marca los anulados', (tester) async {
      await montar(tester);

      expect(find.text('Pagos recibidos'), findsOneWidget);
      expect(find.text('Pedido #1040'), findsNWidgets(2));
      expect(find.text('S/ 40.00'), findsOneWidget);
      expect(find.text('Yape o Plin'), findsOneWidget);
      expect(find.text('Anulado'), findsOneWidget);
    });

    testWidgets('tocar un pedido lo deja listo para abrir en su etapa', (
      tester,
    ) async {
      await montar(tester);

      await tester.tap(find.text('#1040'));
      await tester.pumpAndSettle();

      final pendiente = ProviderScope.containerOf(
        tester.element(find.byType(FichaClienteScreen)),
      ).read(pedidoPorAbrirProvider);
      expect(pendiente?.id, 'b');
      expect(pendiente?.grupo, GrupoPedidos.entregados);
    });

    testWidgets('muestra de 20 en 20 los pedidos', (tester) async {
      await montar(
        tester,
        pedidos: PedidosDoble(
          pedidos: [
            for (var i = 0; i < 25; i++)
              pedido('p$i', numero: 2000 - i, clienteId: 'c1', saldo: 0),
          ],
        ),
      );

      expect(find.text('25 pedidos'), findsOneWidget);
      expect(find.text('#1981'), findsOneWidget);
      expect(find.text('#1980'), findsNothing);

      final boton = find.text('Ver pedidos más antiguos');
      await tester.ensureVisible(boton);
      await tester.pumpAndSettle();
      await tester.tap(boton);
      await tester.pumpAndSettle();
      expect(find.text('#1976'), findsOneWidget);
      expect(find.text('Ver pedidos más antiguos'), findsNothing);
    });

    testWidgets('cliente al contado y sin compras', (tester) async {
      await montar(tester, clienteId: 'c3', pedidos: PedidosDoble());

      expect(find.text('Contado'), findsOneWidget);
      expect(find.text('No tiene crédito.'), findsOneWidget);
      expect(find.text('Aún no compra este año.'), findsOneWidget);
      expect(find.text('Sin compras en 2026.'), findsOneWidget);
      expect(find.text('Aún no hay compras que mostrar.'), findsOneWidget);
      expect(find.text('Sin compras todavía.'), findsOneWidget);
      expect(find.text('Todo cobrado.'), findsOneWidget);
      expect(find.text('Aún no tiene pedidos.'), findsOneWidget);
      expect(find.text('Aún no hay pagos registrados.'), findsOneWidget);
    });

    testWidgets('el gráfico da el monto de cada mes y lo que más compra '
        'sale con sus unidades', (tester) async {
      await montar(tester);

      expect(find.text('Compras por mes'), findsOneWidget);
      expect(find.byTooltip('noviembre 2026: S/ 340.00'), findsOneWidget);
      expect(find.byTooltip('octubre 2026: S/ 0.00'), findsOneWidget);
      expect(find.text('Lo que más compra en 2026'), findsOneWidget);
      expect(find.text('Cerveza Lager'), findsOneWidget);
      // Dos pedidos de 2 cajas x12.
      expect(find.text('48 unidades'), findsOneWidget);
    });

    testWidgets('con compras de otros años se puede elegir el año', (
      tester,
    ) async {
      final pedidos = pedidosDemo();
      pedidos.pedidos.add(
        pedido(
          'v',
          numero: 800,
          clienteId: 'c1',
          estado: EstadoPedido.entregado,
          total: 7000,
          saldo: 0,
          creadoEn: enLima(2025, 11, 10, 9),
        ),
      );
      await montar(tester, pedidos: pedidos);

      // Hasta el mismo día de 2025 compró S/ 70: ahora va S/ 340.
      expect(find.text('386% vs 2025'), findsOneWidget);

      await tester.tap(find.byType(DropdownButton<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2025').last);
      await tester.pumpAndSettle();

      expect(find.text('Lo que más compra en 2025'), findsOneWidget);
      expect(find.byTooltip('noviembre 2025: S/ 70.00'), findsOneWidget);
    });

    testWidgets('Ver pedidos lleva a Pedidos buscando al cliente', (
      tester,
    ) async {
      await montar(tester);

      await tester.tap(find.text('Ver pedidos'));
      await tester.pumpAndSettle();

      final buscado = ProviderScope.containerOf(
        tester.element(find.byType(FichaClienteScreen)),
      ).read(busquedaPorAbrirProvider);
      expect(buscado, 'Bodega El Roble');
    });

    testWidgets('en celular cabe sin cortarse', (tester) async {
      await montarSeccion(
        tester,
        const FichaClienteScreen(clienteId: 'c1'),
        clientes: clientesDemo(),
        pedidos: pedidosDemo(),
        tamano: const Size(390, 3200),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Compras por mes'), findsOneWidget);
      expect(find.text('#1040'), findsOneWidget);
      expect(find.text('Venció el 23 nov 2026'), findsOneWidget);
      expect(find.text('Pedido #1040'), findsNWidgets(2));
    });

    testWidgets('el vendedor también ve la ficha', (tester) async {
      await montar(tester, rol: RolMembresia.vendedor);

      expect(find.text('Vencido S/ 120.00.'), findsOneWidget);
      expect(find.text('Pagos recibidos'), findsOneWidget);
    });

    testWidgets('un cliente que no existe lo dice', (tester) async {
      await montar(tester, clienteId: 'otro');

      expect(find.text('No encontramos este cliente'), findsOneWidget);
      expect(find.byTooltip('Volver'), findsOneWidget);
    });

    testWidgets('si no se pueden leer sus pedidos ofrece reintentar', (
      tester,
    ) async {
      final pedidos = pedidosDemo()..fallarEn = 'listarPedidosDeCliente';
      await montar(tester, pedidos: pedidos);
      expect(find.text('No pudimos cargar esta sección'), findsOneWidget);

      pedidos.fallarEn = null;
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();
      expect(find.text('3 pedidos'), findsOneWidget);
    });

    testWidgets('muestra las otras direcciones de entrega de la bodega', (
      tester,
    ) async {
      await montar(tester, clientes: clientesConDirecciones());

      expect(find.text('Av. Los Olivos 123'), findsOneWidget);
      expect(find.text('Otras direcciones (2)'), findsOneWidget);
      expect(find.text('Almacén'), findsOneWidget);
      expect(find.text('Jr. Unión 456'), findsOneWidget);
      expect(find.text('Ref.: Portón verde'), findsOneWidget);
      expect(find.text('Local 2'), findsOneWidget);
      expect(find.text('Av. Grau 890'), findsOneWidget);
    });

    testWidgets('sin otras direcciones, Entrega muestra solo la del negocio', (
      tester,
    ) async {
      await montar(tester);

      expect(find.text('Av. Los Olivos 123'), findsOneWidget);
      expect(find.textContaining('Otras direcciones'), findsNothing);
    });

    testWidgets('una bodega sin dirección del negocio muestra las otras', (
      tester,
    ) async {
      await montar(
        tester,
        clienteId: 'c2',
        clientes: clientesDemo()
          ..direcciones = {
            'c2': [
              direccionEntrega(
                'dir9',
                clienteId: 'c2',
                etiqueta: 'Depósito',
                direccion: 'Calle Lima 12',
              ),
            ],
          },
      );

      expect(find.text('Sin dirección registrada.'), findsNothing);
      expect(find.text('Otras direcciones (1)'), findsOneWidget);
      expect(find.text('Depósito'), findsOneWidget);
      expect(find.text('Calle Lima 12'), findsOneWidget);
    });

    testWidgets('si no se pueden leer las otras direcciones lo dice y deja '
        'reintentar', (tester) async {
      final clientes = clientesConDirecciones()..fallarEn = 'listarDirecciones';
      await montar(tester, clientes: clientes);

      expect(find.text('Av. Los Olivos 123'), findsOneWidget);
      expect(
        find.text('No pudimos leer sus otras direcciones.'),
        findsOneWidget,
      );

      clientes.fallarEn = null;
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();
      expect(find.text('Almacén'), findsOneWidget);
      expect(find.text('No pudimos leer sus otras direcciones.'), findsNothing);
    });

    testWidgets('en celular las otras direcciones caben sin cortarse', (
      tester,
    ) async {
      await montarSeccion(
        tester,
        const FichaClienteScreen(clienteId: 'c1'),
        clientes: clientesConDirecciones(),
        pedidos: pedidosDemo(),
        tamano: const Size(390, 3600),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Otras direcciones (2)'), findsOneWidget);
      expect(find.text('Ref.: Portón verde'), findsOneWidget);
    });
  });
}
