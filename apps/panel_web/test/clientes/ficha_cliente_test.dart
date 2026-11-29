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
      expect(find.text('S/ 50.00'), findsOneWidget);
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
      RolMembresia rol = RolMembresia.admin,
    }) async {
      final doble = pedidos ?? pedidosDemo();
      await montarSeccion(
        tester,
        FichaClienteScreen(clienteId: clienteId),
        clientes: clientesDemo(),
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
      // Compras: 180 + 160 este mes; el cancelado no cuenta.
      expect(find.text('S/ 340.00'), findsNWidgets(2));
      expect(find.text('2 pedidos este mes.'), findsOneWidget);
      expect(find.text('2 pedidos desde el 2 nov 2026.'), findsOneWidget);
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
      await tester.tap(boton);
      await tester.pumpAndSettle();
      expect(find.text('#1976'), findsOneWidget);
      expect(find.text('Ver pedidos más antiguos'), findsNothing);
    });

    testWidgets('cliente al contado y sin compras', (tester) async {
      await montar(tester, clienteId: 'c3', pedidos: PedidosDoble());

      expect(find.text('Contado'), findsOneWidget);
      expect(find.text('No tiene crédito.'), findsOneWidget);
      expect(find.text('Aún no compra.'), findsOneWidget);
      expect(find.text('Todo cobrado.'), findsOneWidget);
      expect(find.text('Aún no tiene pedidos.'), findsOneWidget);
      expect(find.text('Aún no hay pagos registrados.'), findsOneWidget);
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
  });
}
