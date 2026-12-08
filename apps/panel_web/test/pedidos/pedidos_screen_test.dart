import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:panel_web/src/features/pedidos/domain/pedidos_en_vivo.dart';
import 'package:panel_web/src/features/pedidos/domain/pedidos_repositorio.dart';
import 'package:panel_web/src/features/pedidos/presentation/pedido_detalle.dart';
import 'package:panel_web/src/features/pedidos/presentation/pedidos_providers.dart';
import 'package:panel_web/src/features/pedidos/presentation/pedidos_screen.dart';
import 'package:panel_web/src/shared/widgets/selector_buscable.dart';
import 'package:panel_web/src/shared/widgets/tabla_panel.dart';

import '../soporte/dobles.dart';
import '../soporte/dobles_clientes.dart';
import '../soporte/dobles_en_vivo.dart';
import '../soporte/dobles_pedidos.dart';
import '../soporte/dobles_reportes.dart';
import '../soporte/montar.dart';

ClientesDoble clientesDemo() => ClientesDoble(
  clientes: [
    cliente(
      'c1',
      nombre: 'Bodega El Roble',
      telefono: '987654321',
      limiteCentimos: 500000,
      plazoDias: 15,
    ),
    cliente('c2', nombre: 'Licorería La Esquina'),
    cliente('c3', nombre: 'Tienda Vieja', activo: false),
  ],
);

CatalogoDoble catalogoDemo() => CatalogoDoble(
  productos: [
    producto(
      'p1',
      nombre: 'Cerveza Lager',
      fisico: 120,
      presentaciones: [
        presentacion('bot', nombre: 'Botella', precio: 450),
        presentacion('caja', nombre: 'Caja x12', factor: 12, precio: 5000),
      ],
    ),
    producto(
      'p2',
      nombre: 'Ron Oculto',
      activo: false,
      presentaciones: [presentacion('ron', productoId: 'p2')],
    ),
    producto(
      'p3',
      nombre: 'Cigarros Sueltos',
      aceptaCredito: false,
      presentaciones: [
        presentacion('caj', productoId: 'p3', nombre: 'Cajetilla', precio: 900),
      ],
    ),
  ],
);

PedidosDoble pedidosDemo() => PedidosDoble(
  pedidos: [
    pedido('a', numero: 1043, nota: 'Tocar el timbre'),
    pedido(
      'b',
      numero: 1042,
      clienteId: 'c2',
      estado: EstadoPedido.confirmado,
      total: 20000,
    ),
    pedido(
      'c',
      numero: 1041,
      estado: EstadoPedido.entregado,
      condicion: CondicionPago.credito,
      saldo: 6000,
      venceEn: ahoraDePrueba.subtract(const Duration(days: 2)),
    ),
  ],
  pagos: {
    'c': [pago('pg1', pedidoId: 'c')],
  },
);

Future<PedidosDoble> montar(
  WidgetTester tester, {
  PedidosDoble? pedidos,
  ExportadorDoble? exportador,
  AvisosDoble? avisos,
  ClientesDoble? clientes,
  RolMembresia rol = RolMembresia.admin,
  Size tamano = const Size(1440, 900),
}) async {
  final doble = pedidos ?? pedidosDemo();
  await montarSeccion(
    tester,
    const PedidosScreen(),
    pedidos: doble,
    exportador: exportador,
    avisos: avisos,
    clientes: clientes ?? clientesDemo(),
    catalogo: catalogoDemo(),
    rol: rol,
    tamano: tamano,
  );
  return doble;
}

/// Toca algo del detalle, que puede haber quedado más abajo de lo que se ve.
Future<void> tocar(WidgetTester tester, Finder objetivo) async {
  await tester.ensureVisible(objetivo);
  await tester.pumpAndSettle();
  await tester.tap(objetivo);
  await tester.pumpAndSettle();
}

Future<void> abrir(WidgetTester tester, String numero) async {
  await tester.tap(find.text(numero));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('abre en "Por confirmar", con el conteo de cada etapa', (
    tester,
  ) async {
    await montar(tester);

    expect(find.text('Por confirmar (1)'), findsOneWidget);
    expect(find.text('Confirmados (1)'), findsOneWidget);
    expect(find.text('En camino (0)'), findsOneWidget);
    expect(find.text('Por recoger (0)'), findsOneWidget);
    expect(find.text('Entregados (1)'), findsOneWidget);
    expect(find.text('#1043'), findsOneWidget);
    expect(find.text('Bodega El Roble'), findsOneWidget);
    expect(find.text('#1042'), findsNothing);
    expect(find.text('Elige un pedido'), findsOneWidget);
  });

  testWidgets('el pedido abierto se mantiene al cambiar de etapa', (
    tester,
  ) async {
    await montar(tester);
    await abrir(tester, '#1043');
    expect(find.text('Pedido #1043'), findsOneWidget);

    for (final etapa in [
      'Confirmados (1)',
      'En camino (0)',
      'Entregados (1)',
      'Cancelados (0)',
    ]) {
      await tester.tap(find.widgetWithText(ChoiceChip, etapa));
      await tester.pumpAndSettle();
      expect(find.text('Pedido #1043'), findsOneWidget, reason: etapa);
    }

    // Al elegir otro pedido, se muestra ese.
    await tester.tap(find.widgetWithText(ChoiceChip, 'Entregados (1)'));
    await tester.pumpAndSettle();
    await abrir(tester, '#1041');
    expect(find.text('Pedido #1041'), findsOneWidget);
    expect(find.text('Pedido #1043'), findsNothing);
  });

  testWidgets('la X cierra solo el pedido: el panel queda invitando a '
      'elegir otro', (tester) async {
    await montar(tester);
    await abrir(tester, '#1043');
    expect(find.text('Pedido #1043'), findsOneWidget);

    await tester.tap(find.byTooltip('Cerrar detalle'));
    await tester.pumpAndSettle();

    expect(find.text('Pedido #1043'), findsNothing);
    expect(find.text('Elige un pedido'), findsOneWidget);
  });

  testWidgets('la flecha desliza el panel fuera y lo trae; elegir un pedido '
      'también lo trae', (tester) async {
    await montar(tester);
    final conPanel = tester.getSize(find.byType(TablaPanel)).width;

    await tester.tap(find.byTooltip('Ocultar el panel del pedido'));
    await tester.pumpAndSettle();
    final sinPanel = tester.getSize(find.byType(TablaPanel)).width;
    expect(sinPanel, greaterThan(conPanel + 300));
    expect(find.byTooltip('Mostrar el panel del pedido'), findsOneWidget);

    // Elegir un pedido lo vuelve a mostrar, con su detalle.
    await abrir(tester, '#1043');
    expect(tester.getSize(find.byType(TablaPanel)).width, conPanel);
    expect(find.text('Pedido #1043'), findsOneWidget);

    // Oculto con un pedido abierto, al volver sigue ese pedido.
    await tester.tap(find.byTooltip('Ocultar el panel del pedido'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Mostrar el panel del pedido'));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(TablaPanel)).width, conPanel);
    expect(find.text('Pedido #1043'), findsOneWidget);
  });

  testWidgets('en una ventana mediana el detalle sigue al lado, sin diálogo', (
    tester,
  ) async {
    await montar(tester, tamano: const Size(900, 900));
    await abrir(tester, '#1043');

    expect(find.byType(Dialog), findsNothing);
    expect(find.text('Pedido #1043'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cambiar de etapa y buscar; una etapa vacía lo dice', (
    tester,
  ) async {
    await montar(tester);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Confirmados (1)'));
    await tester.pumpAndSettle();
    expect(find.text('#1042'), findsOneWidget);
    expect(find.text('Licorería La Esquina'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'roble');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.text('Ningún pedido coincide'), findsOneWidget);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Quitar búsqueda'));
    await tester.pumpAndSettle();
    expect(find.text('#1042'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'En camino (0)'));
    await tester.pumpAndSettle();
    expect(find.text('No hay pedidos en camino'), findsOneWidget);
  });

  testWidgets('el detalle muestra cliente, nota, productos, total y cobro', (
    tester,
  ) async {
    await montar(tester);
    await abrir(tester, '#1043');

    expect(find.text('Pedido #1043'), findsOneWidget);
    expect(find.text('Reparto · Av. Los Olivos 123'), findsOneWidget);
    expect(find.text('Cel. 987654321'), findsOneWidget);
    expect(find.text('Tocar el timbre'), findsOneWidget);
    expect(find.text('Cerveza Lager'), findsOneWidget);
    expect(find.text('2 × Caja x12 a S/ 50.00'), findsOneWidget);
    expect(find.text('Al contado'), findsOneWidget);
    expect(find.text('Cobrado S/ 0.00 · falta S/ 100.00'), findsOneWidget);
    expect(find.text('Confirmar pedido'), findsOneWidget);
    expect(find.text('Rechazar'), findsOneWidget);
  });

  testWidgets('confirmar avanza el pedido, avisa y lo saca de la etapa', (
    tester,
  ) async {
    final pedidos = await montar(tester);
    await abrir(tester, '#1043');

    await tester.tap(find.text('Confirmar pedido'));
    await tester.pumpAndSettle();

    expect(pedidos.llamadas, ['cambiarEstado a confirmado nota=null']);
    expect(find.text('Pedido #1043: confirmado.'), findsOneWidget);
    expect(find.text('Por confirmar (0)'), findsOneWidget);
    expect(find.text('Confirmados (2)'), findsOneWidget);
    // El detalle sigue abierto y ya ofrece el paso siguiente.
    expect(find.text('Marcar en camino'), findsOneWidget);
    expect(find.text('Cancelar pedido'), findsOneWidget);
  });

  testWidgets('rechazar exige un motivo y lo manda como nota', (tester) async {
    final pedidos = await montar(tester);
    await abrir(tester, '#1043');

    await tester.tap(find.text('Rechazar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Rechazar pedido'));
    await tester.pump();
    expect(find.text('Escribe el motivo.'), findsOneWidget);
    expect(pedidos.llamadas, isEmpty);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Motivo (lo verá tu cliente)'),
      ' Sin stock ',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Rechazar pedido'));
    await tester.pumpAndSettle();

    expect(pedidos.llamadas, ['cambiarEstado a cancelado nota=Sin stock']);
    expect(find.text('Pedido #1043 cancelado.'), findsOneWidget);
    expect(find.text('Motivo de la cancelación'), findsOneWidget);
    expect(
      find.text('Pedido cancelado: no hay nada que cobrar.'),
      findsOneWidget,
    );
    // Un pedido cancelado ya no admite acciones.
    expect(find.text('Confirmar pedido'), findsNothing);
    expect(find.text('Registrar pago'), findsNothing);
  });

  testWidgets('si no se puede cancelar por tener pagos, lo explica en el '
      'diálogo', (tester) async {
    final pedidos = pedidosDemo()
      ..fallarEn = 'cambiarEstado'
      ..motivo = MotivoErrorPedidos.estadoNoPermite;
    await montar(tester, pedidos: pedidos);
    await abrir(tester, '#1043');

    await tester.tap(find.text('Rechazar'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Motivo (lo verá tu cliente)'),
      'Duplicado',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Rechazar pedido'));
    await tester.pumpAndSettle();

    expect(find.textContaining('primero anula sus pagos'), findsOneWidget);
    expect(
      find.widgetWithText(FilledButton, 'Rechazar pedido'),
      findsOneWidget,
    );
  });

  testWidgets('pedido a crédito vencido: lo marca y muestra sus pagos', (
    tester,
  ) async {
    await montar(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Entregados (1)'));
    await tester.pumpAndSettle();
    await abrir(tester, '#1041');

    expect(find.text('A crédito: vence el 23 nov 2026'), findsOneWidget);
    expect(find.text('Vencido'), findsOneWidget);
    expect(find.text('Cobrado S/ 40.00 · falta S/ 60.00'), findsOneWidget);
    expect(find.textContaining('Efectivo'), findsOneWidget);
    // Entregado: ya no avanza ni se cancela, pero se sigue cobrando.
    expect(find.text('Marcar entregado'), findsNothing);
    expect(find.text('Cancelar pedido'), findsNothing);
    expect(find.text('Registrar pago'), findsOneWidget);
  });

  testWidgets('registrar pago: propone el saldo, no deja pasarse y guarda', (
    tester,
  ) async {
    final pedidos = await montar(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Entregados (1)'));
    await tester.pumpAndSettle();
    await abrir(tester, '#1041');

    await tocar(tester, find.text('Registrar pago'));
    expect(
      find.text('Pedido #1041. Falta cobrar S/ 60.00 de S/ 100.00.'),
      findsOneWidget,
    );
    final monto = find.widgetWithText(TextFormField, 'Monto recibido');
    expect(
      find.descendant(of: monto, matching: find.text('60.00')),
      findsOneWidget,
    );

    await tester.enterText(monto, '60.01');
    await tester.tap(find.widgetWithText(FilledButton, 'Registrar pago'));
    await tester.pump();
    expect(find.text('Máximo S/ 60.00: es lo que falta.'), findsOneWidget);
    expect(pedidos.llamadas, isEmpty);

    await tester.enterText(monto, '25,50');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'N.º de operación (opcional)'),
      'YAPE-123',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Registrar pago'));
    await tester.pumpAndSettle();

    expect(pedidos.llamadas, ['registrarPago c 2550 efectivo ref=YAPE-123']);
    expect(find.text('Pago registrado.'), findsOneWidget);
  });

  testWidgets('anular un pago pide motivo; el vendedor no puede anular', (
    tester,
  ) async {
    final pedidos = await montar(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Entregados (1)'));
    await tester.pumpAndSettle();
    await abrir(tester, '#1041');

    await tocar(tester, find.byTooltip('Anular pago de S/ 40.00'));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Motivo'),
      'Monto equivocado',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Anular pago'));
    await tester.pumpAndSettle();

    expect(pedidos.llamadas, ['anularPago pg1 Monto equivocado']);
    expect(find.text('Pago anulado.'), findsOneWidget);
  });

  testWidgets('el vendedor cobra pero no ve el botón de anular pagos', (
    tester,
  ) async {
    await montar(tester, rol: RolMembresia.vendedor);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Entregados (1)'));
    await tester.pumpAndSettle();
    await abrir(tester, '#1041');

    expect(find.text('Registrar pago'), findsOneWidget);
    expect(find.byTooltip('Anular pago de S/ 40.00'), findsNothing);
  });

  testWidgets('nuevo pedido: valida, ofrece solo clientes y productos '
      'activos, estima el total y registra', (tester) async {
    final pedidos = await montar(tester);

    await tester.tap(find.text('Nuevo pedido'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Registrar pedido'));
    await tester.pump();
    expect(find.text('Elige un cliente.'), findsOneWidget);
    expect(find.text('Elige un producto.'), findsOneWidget);
    expect(pedidos.llamadas, isEmpty);

    await tester.tap(find.widgetWithText(SelectorBuscable<String>, 'Cliente'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(OpcionesSelector<String>),
        matching: find.text('Tienda Vieja'),
      ),
      findsNothing,
    );
    await tester.tap(find.text('Licorería La Esquina').last);
    await tester.pumpAndSettle();
    expect(find.text('Este cliente no tiene crédito.'), findsOneWidget);

    await tester.tap(
      find.widgetWithText(SelectorBuscable<String>, 'Producto 1'),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Ron Oculto'), findsNothing);
    await tester.tap(find.text('Cerveza Lager · Caja x12').last);
    await tester.pumpAndSettle();
    expect(find.text('Disponibles: 10 · S/ 50.00 c/u'), findsOneWidget);

    final cantidad = find.widgetWithText(TextFormField, 'Cantidad');
    await tester.enterText(cantidad, '11');
    await tester.tap(find.text('Registrar pedido'));
    await tester.pump();
    expect(find.text('Solo hay 10.'), findsOneWidget);

    await tester.enterText(cantidad, '3');
    await tester.pump();
    expect(find.text('S/ 150.00'), findsOneWidget);

    await tester.tap(find.text('Registrar pedido'));
    await tester.pumpAndSettle();

    expect(pedidos.llamadas, [
      'crearPedido d1 cliente=c2 cajax3 reparto contado metodo=null nota=',
    ]);
    expect(find.text('Pedido registrado.'), findsOneWidget);
    // Queda elegido el pedido nuevo.
    expect(find.text('Pedido #99'), findsOneWidget);
  });

  testWidgets('nuevo pedido: con un producto que solo se vende al contado no '
      'se ofrece crédito, y vuelve al quitarlo', (tester) async {
    final pedidos = await montar(tester);

    Future<void> elegir(String selector, String opcion) async {
      await tester.tap(find.widgetWithText(SelectorBuscable<String>, selector));
      await tester.pumpAndSettle();
      await tester.tap(find.text(opcion).last);
      await tester.pumpAndSettle();
    }

    final formaDePago = find.widgetWithText(
      SelectorBuscable<CondicionPago>,
      'Forma de pago',
    );
    Future<void> abrirFormaDePago() async {
      await tester.ensureVisible(formaDePago);
      await tester.tap(formaDePago);
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('Nuevo pedido'));
    await tester.pumpAndSettle();
    // Bodega El Roble tiene crédito: con un producto normal se puede elegir.
    await elegir('Cliente', 'Bodega El Roble');
    await elegir('Producto 1', 'Cerveza Lager · Caja x12');
    await abrirFormaDePago();
    await tester.tap(find.text('A crédito').last);
    await tester.pumpAndSettle();

    // Al sumar los cigarros, que solo se venden al contado, el pedido
    // vuelve al contado y se explica por qué.
    await tester.tap(find.text('Agregar producto'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(SelectorBuscable<String>, 'Producto 2'),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Solo contado'), findsOneWidget);
    await tester.tap(find.text('Cigarros Sueltos · Cajetilla').last);
    await tester.pumpAndSettle();

    expect(
      find.text('Cigarros Sueltos solo se vende al contado.'),
      findsOneWidget,
    );
    await abrirFormaDePago();
    expect(find.text('A crédito'), findsNothing);
    await tester.tap(find.text('Al contado').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Registrar pedido'));
    await tester.tap(find.text('Registrar pedido'));
    await tester.pumpAndSettle();

    expect(pedidos.llamadas, [
      'crearPedido d1 cliente=c1 cajax1,cajx1 reparto contado metodo=null '
          'nota=',
    ]);
  });

  testWidgets('nuevo pedido en celular: el producto y la forma de pago van a '
      'todo el ancho, con la cantidad y el método debajo', (tester) async {
    await montar(tester, tamano: const Size(390, 844));

    await tester.tap(find.text('Nuevo pedido'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final cliente = tester.getRect(
      find.widgetWithText(SelectorBuscable<String>, 'Cliente'),
    );
    // Antes el producto compartía línea con la cantidad y quedaba en "Prod…".
    final producto = tester.getRect(
      find.widgetWithText(SelectorBuscable<String>, 'Producto 1'),
    );
    final cantidad = tester.getRect(
      find.widgetWithText(TextFormField, 'Cantidad'),
    );
    expect(producto.width, cliente.width);
    expect(cantidad.top, greaterThan(producto.bottom));
    expect(
      tester.getRect(find.byTooltip('Quitar producto 1')).right,
      lessThanOrEqualTo(cliente.right),
    );

    final formaDePago = tester.getRect(
      find.widgetWithText(SelectorBuscable<CondicionPago>, 'Forma de pago'),
    );
    final metodo = tester.getRect(
      find.widgetWithText(
        SelectorBuscable<MetodoPago>,
        'Piensa pagar con (opcional)',
      ),
    );
    expect(formaDePago.width, cliente.width);
    expect(metodo.width, cliente.width);
    expect(metodo.top, greaterThan(formaDePago.bottom));
  });

  testWidgets('nuevo pedido en escritorio: producto y cantidad siguen en la '
      'misma línea', (tester) async {
    await montar(tester);

    await tester.tap(find.text('Nuevo pedido'));
    await tester.pumpAndSettle();

    final producto = tester.getRect(
      find.widgetWithText(SelectorBuscable<String>, 'Producto 1'),
    );
    final cantidad = tester.getRect(
      find.widgetWithText(TextFormField, 'Cantidad'),
    );
    expect(cantidad.top, producto.top);
    expect(cantidad.width, 110);
    expect(
      tester
          .getRect(
            find.widgetWithText(
              SelectorBuscable<MetodoPago>,
              'Piensa pagar con (opcional)',
            ),
          )
          .top,
      tester
          .getRect(
            find.widgetWithText(
              SelectorBuscable<CondicionPago>,
              'Forma de pago',
            ),
          )
          .top,
    );
  });

  testWidgets('nuevo pedido: se puede registrar para que el cliente pase a '
      'recogerlo', (tester) async {
    final pedidos = await montar(tester);

    await tester.tap(find.text('Nuevo pedido'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(SelectorBuscable<String>, 'Cliente'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Licorería La Esquina').last);
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(SelectorBuscable<String>, 'Producto 1'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cerveza Lager · Caja x12').last);
    await tester.pumpAndSettle();

    await tester.tap(
      find.widgetWithText(SelectorBuscable<DespachoPedido>, 'Entrega'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pasa a recogerlo').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Registrar pedido'));
    await tester.pumpAndSettle();

    expect(pedidos.llamadas, [
      'crearPedido d1 cliente=c2 cajax1 recojo contado metodo=null nota=',
    ]);
    // El pedido abierto dice que no hay que llevarlo.
    expect(find.text('Pedido #99'), findsOneWidget);
    expect(find.text('Recoge en tienda: no hay que llevarlo.'), findsOneWidget);
  });

  group('nuevo pedido: dirección de entrega', () {
    // Bodega El Roble registró en la app un almacén además de su tienda.
    ClientesDoble conAlmacen() => clientesDemo()
      ..direcciones = {
        'c1': [
          direccionEntrega(
            'dir1',
            clienteId: 'c1',
            etiqueta: 'Almacén',
            direccion: 'Jr. Unión 456',
          ),
        ],
      };

    final direccion = find.widgetWithText(
      SelectorBuscable<String>,
      'Dirección de entrega',
    );

    Future<void> elegir(
      WidgetTester tester,
      Finder selector,
      String opcion,
    ) async {
      await tocar(tester, selector);
      await tester.tap(find.text(opcion).last);
      await tester.pumpAndSettle();
    }

    Future<void> empezar(WidgetTester tester, String cliente) async {
      await tester.tap(find.text('Nuevo pedido'));
      await tester.pumpAndSettle();
      await elegir(
        tester,
        find.widgetWithText(SelectorBuscable<String>, 'Cliente'),
        cliente,
      );
      await elegir(
        tester,
        find.widgetWithText(SelectorBuscable<String>, 'Producto 1'),
        'Cerveza Lager · Caja x12',
      );
    }

    testWidgets('con reparto se elige otra dirección del cliente y viaja con '
        'el pedido', (tester) async {
      final pedidos = await montar(tester, clientes: conAlmacen());
      await empezar(tester, 'Bodega El Roble');

      await elegir(tester, direccion, 'Almacén');
      await tocar(tester, find.text('Registrar pedido'));

      expect(pedidos.llamadas, [
        'crearPedido d1 cliente=c1 cajax1 reparto contado metodo=null nota= '
            'direccion=dir1',
      ]);
    });

    testWidgets('sin tocar el selector, el pedido va a la dirección del '
        'negocio', (tester) async {
      final pedidos = await montar(tester, clientes: conAlmacen());
      await empezar(tester, 'Bodega El Roble');

      await tester.ensureVisible(direccion);
      expect(
        find.descendant(
          of: direccion,
          matching: find.text('Dirección del negocio'),
        ),
        findsOneWidget,
      );
      await tocar(tester, find.text('Registrar pedido'));

      expect(pedidos.llamadas, [
        'crearPedido d1 cliente=c1 cajax1 reparto contado metodo=null nota=',
      ]);
    });

    testWidgets('si pasa a recogerlo, la dirección elegida ya no cuenta', (
      tester,
    ) async {
      final pedidos = await montar(tester, clientes: conAlmacen());
      await empezar(tester, 'Bodega El Roble');
      await elegir(tester, direccion, 'Almacén');

      await elegir(
        tester,
        find.widgetWithText(SelectorBuscable<DespachoPedido>, 'Entrega'),
        'Pasa a recogerlo',
      );
      expect(direccion, findsNothing);
      await tocar(tester, find.text('Registrar pedido'));

      expect(pedidos.llamadas, [
        'crearPedido d1 cliente=c1 cajax1 recojo contado metodo=null nota=',
      ]);
    });

    testWidgets('si el cliente borró la dirección elegida, el pedido no sale '
        'y el selector se pone al día', (tester) async {
      final clientes = conAlmacen();
      final pedidos = pedidosDemo()
        ..fallarEn = 'crearPedido'
        ..motivo = MotivoErrorPedidos.datoInvalido;
      await montar(tester, clientes: clientes, pedidos: pedidos);
      await empezar(tester, 'Bodega El Roble');
      await elegir(tester, direccion, 'Almacén');

      // Mientras tanto, la bodega borra su almacén desde la app.
      clientes.direcciones = {};
      await tocar(tester, find.text('Registrar pedido'));
      expect(
        find.text(
          'Hay un dato que no es válido. Revísalo e inténtalo de nuevo.',
        ),
        findsOneWidget,
      );
      expect(direccion, findsNothing);

      pedidos.fallarEn = null;
      await tocar(tester, find.text('Registrar pedido'));
      expect(pedidos.llamadas, [
        'crearPedido d1 cliente=c1 cajax1 reparto contado metodo=null nota=',
      ]);
    });

    testWidgets('al cambiar de cliente se olvida la dirección del anterior', (
      tester,
    ) async {
      final pedidos = await montar(tester, clientes: conAlmacen());
      await empezar(tester, 'Bodega El Roble');
      await elegir(tester, direccion, 'Almacén');

      // La Esquina no tiene otras direcciones: no hay nada que elegir.
      await elegir(
        tester,
        find.widgetWithText(SelectorBuscable<String>, 'Cliente'),
        'Licorería La Esquina',
      );
      expect(direccion, findsNothing);
      await tocar(tester, find.text('Registrar pedido'));

      expect(pedidos.llamadas, [
        'crearPedido d1 cliente=c2 cajax1 reparto contado metodo=null nota=',
      ]);
    });
  });

  testWidgets('un pedido listo para recoger va en su propia etapa, no en '
      '"En camino"', (tester) async {
    final pedidos = pedidosDemo();
    pedidos.pedidos = [
      ...pedidos.pedidos,
      pedido(
        'r',
        numero: 1040,
        clienteId: 'c2',
        estado: EstadoPedido.listoRecojo,
        despacho: DespachoPedido.recojo,
      ),
    ];
    await montar(tester, pedidos: pedidos);

    expect(find.text('En camino (0)'), findsOneWidget);
    expect(find.text('Por recoger (1)'), findsOneWidget);
    // En la lista se ve cómo se entrega cada pedido.
    expect(find.textContaining('Reparto · 1 producto'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Por recoger (1)'));
    await tester.pumpAndSettle();
    expect(find.text('#1040'), findsOneWidget);
    expect(
      find.text('Recoge en tienda · 1 producto · Listo para recoger'),
      findsOneWidget,
    );

    await abrir(tester, '#1040');
    expect(find.text('Recoge en tienda: no hay que llevarlo.'), findsOneWidget);
    expect(find.textContaining('Av. Los Olivos 123'), findsNothing);
    expect(
      find.widgetWithText(FilledButton, 'Marcar entregado'),
      findsOneWidget,
    );
  });

  testWidgets('nuevo pedido: si la base de datos lo rechaza por crédito, lo '
      'explica sin cerrar', (tester) async {
    final pedidos = pedidosDemo()
      ..fallarEn = 'crearPedido'
      ..motivo = MotivoErrorPedidos.credito;
    await montar(tester, pedidos: pedidos);

    await tester.tap(find.text('Nuevo pedido'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(SelectorBuscable<String>, 'Cliente'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bodega El Roble').last);
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(SelectorBuscable<String>, 'Producto 1'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cerveza Lager · Botella').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Registrar pedido'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Este pedido no puede ir a crédito'),
      findsOneWidget,
    );
    expect(find.text('Nuevo pedido'), findsWidgets);
  });

  testWidgets('descargar la guía en PDF usa el pedido, su cliente y el '
      'distribuidor, y avisa', (tester) async {
    final exportador = ExportadorDoble();
    await montar(tester, exportador: exportador);
    await abrir(tester, '#1043');

    final boton = find.text('Descargar guía en PDF');
    await tester.ensureVisible(boton);
    await tester.tap(boton);
    await tester.pumpAndSettle();

    expect(exportador.llamadas, [
      'guia #1043 de Distribuidor d1 para Bodega El Roble',
    ]);
    expect(find.text('Se descargó la guía del pedido #1043.'), findsOneWidget);
  });

  testWidgets('si se cancela al guardar la guía, no dice que se descargó', (
    tester,
  ) async {
    final exportador = ExportadorDoble()..cancelar = true;
    await montar(tester, exportador: exportador);
    await abrir(tester, '#1043');

    final boton = find.text('Descargar guía en PDF');
    await tester.ensureVisible(boton);
    await tester.tap(boton);
    await tester.pumpAndSettle();

    expect(exportador.llamadas, hasLength(1));
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('si la guía no se puede generar, lo dice', (tester) async {
    final exportador = ExportadorDoble()..fallar = true;
    await montar(tester, exportador: exportador);
    await abrir(tester, '#1043');

    final boton = find.text('Descargar guía en PDF');
    await tester.ensureVisible(boton);
    await tester.tap(boton);
    await tester.pumpAndSettle();

    expect(
      find.text('No pudimos generar la guía. Inténtalo de nuevo.'),
      findsOneWidget,
    );
    expect(exportador.llamadas, isEmpty);
  });

  testWidgets('sin pedidos invita a registrar uno', (tester) async {
    await montar(tester, pedidos: PedidosDoble());

    expect(find.text('Aún no tienes pedidos'), findsOneWidget);
    expect(find.text('Nuevo pedido'), findsOneWidget);
  });

  testWidgets('en tablet la página se desplaza entera y el detalle se abre en '
      'una ventana', (tester) async {
    await montar(tester, tamano: const Size(760, 900));

    // Tabla, sin panel al lado.
    expect(find.byType(SliverTablaPanel), findsOneWidget);
    expect(find.text('Elige un pedido'), findsNothing);
    await abrir(tester, '#1043');

    expect(find.text('Pedido #1043'), findsOneWidget);
    await tester.tap(find.byTooltip('Cerrar detalle'));
    await tester.pumpAndSettle();
    expect(find.text('Pedido #1043'), findsNothing);
  });

  testWidgets('en celular cada pedido es una tarjeta con el cliente primero, '
      'y el detalle ocupa la pantalla', (tester) async {
    await montar(tester, tamano: const Size(390, 844));

    expect(find.byType(SliverTablaPanel), findsNothing);
    expect(find.text('#1043 · Bodega El Roble'), findsOneWidget);
    // Las etapas siguen a la vista, en una fila.
    expect(
      find.widgetWithText(ChoiceChip, 'Por confirmar (1)'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('#1043 · Bodega El Roble'));
    await tester.pumpAndSettle();
    expect(find.text('Pedido #1043'), findsOneWidget);
    // A pantalla completa: tan ancho como el celular.
    expect(tester.getSize(find.byType(PedidoDetalle)).width, 390);

    await tester.tap(find.byTooltip('Cerrar detalle'));
    await tester.pumpAndSettle();
    expect(find.text('Pedido #1043'), findsNothing);
    // La lista sigue en su etapa.
    expect(find.text('#1043 · Bodega El Roble'), findsOneWidget);
  });

  group('en vivo', () {
    testWidgets('el indicador dice si la lista se actualiza sola', (
      tester,
    ) async {
      final avisos = AvisosDoble();
      await montar(tester, avisos: avisos);
      expect(find.text('Conectando…'), findsOneWidget);

      avisos.emitir(const ConexionEnVivo(conectada: true));
      await tester.pumpAndSettle();
      expect(find.text('En vivo'), findsOneWidget);

      avisos.emitir(const ConexionEnVivo(conectada: false));
      await tester.pumpAndSettle();
      expect(find.text('Sin conexión en vivo'), findsOneWidget);
      expect(
        find.byTooltip(
          'Los pedidos nuevos no aparecen solos. Usa Actualizar para verlos.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('si la conexión se corta, vuelve a conectar sola y relee', (
      tester,
    ) async {
      final avisos = AvisosDoble();
      final pedidos = await montar(tester, avisos: avisos);
      avisos.emitir(const ConexionEnVivo(conectada: true));
      await tester.pumpAndSettle();
      expect(avisos.escuchados, ['d1']);

      avisos.emitir(const ConexionEnVivo(conectada: false));
      await tester.pumpAndSettle();
      expect(find.text('Sin conexión en vivo'), findsOneWidget);

      await tester.pump(PedidosEnVivo.esperaReconexion);
      await tester.pumpAndSettle();
      expect(avisos.escuchados, ['d1', 'd1']);
      expect(find.text('Conectando…'), findsOneWidget);

      final lecturas = pedidos.lecturas;
      avisos.emitir(const ConexionEnVivo(conectada: true));
      await tester.pumpAndSettle();
      expect(find.text('En vivo'), findsOneWidget);
      expect(pedidos.lecturas, greaterThan(lecturas));
    });

    testWidgets('un pedido que llega aparece solo, con su etapa contada', (
      tester,
    ) async {
      final avisos = AvisosDoble();
      final pedidos = await montar(tester, avisos: avisos);
      expect(find.text('Por confirmar (1)'), findsOneWidget);

      pedidos.pedidos = [
        pedido('n', numero: 1044, clienteId: 'c2'),
        ...pedidos.pedidos,
      ];
      avisos.emitir(const PedidoNuevo(id: 'n', numero: 1044, clienteId: 'c2'));
      await tester.pumpAndSettle();

      expect(find.text('Por confirmar (2)'), findsOneWidget);
      expect(find.text('#1044'), findsOneWidget);
    });

    testWidgets('un cambio hecho en otra sesión mueve el pedido de etapa', (
      tester,
    ) async {
      final avisos = AvisosDoble();
      final pedidos = await montar(tester, avisos: avisos);
      await abrir(tester, '#1043');
      expect(find.text('Confirmar pedido'), findsOneWidget);

      pedidos.pedidos = [
        for (final p in pedidos.pedidos)
          p.id == 'a' ? p.copyWith(estado: EstadoPedido.confirmado) : p,
      ];
      avisos.emitir(const PedidoCambiado('a'));
      await tester.pumpAndSettle();

      expect(find.text('Por confirmar (0)'), findsOneWidget);
      expect(find.text('Confirmados (2)'), findsOneWidget);
      // El detalle abierto también se actualiza.
      expect(find.text('Confirmar pedido'), findsNothing);
    });

    testWidgets('abrir un pedido desde el aviso lo muestra en Por confirmar', (
      tester,
    ) async {
      await montar(tester);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Entregados (1)'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'esquina');
      await tester.pumpAndSettle(const Duration(milliseconds: 400));

      ProviderScope.containerOf(tester.element(find.byType(PedidosScreen)))
          .read(pedidoPorAbrirProvider.notifier)
          .abrir('a');
      await tester.pumpAndSettle();

      final chip = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, 'Por confirmar (1)'),
      );
      expect(chip.selected, isTrue);
      expect(find.text('Pedido #1043'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
    });
  });

  group('páginas y búsqueda', () {
    PedidosDoble muchos() => PedidosDoble(
      pedidos: [for (var i = 0; i < 60; i++) pedido('p$i', numero: 2000 - i)],
    );

    testWidgets('trae de 50 en 50 y ofrece ver los más antiguos', (
      tester,
    ) async {
      final pedidos = await montar(tester, pedidos: muchos());
      expect(pedidos.paginas, ['porConfirmar 0+50 -']);
      expect(find.text('Por confirmar (60)'), findsOneWidget);

      await tester.tap(find.text('Ver pedidos más antiguos'));
      await tester.pumpAndSettle();

      expect(pedidos.paginas.last, 'porConfirmar 50+50 -');
      expect(find.text('Ver pedidos más antiguos'), findsNothing);
    });

    testWidgets('si no puede traer más, lo dice y deja reintentar', (
      tester,
    ) async {
      final pedidos = await montar(tester, pedidos: muchos());
      pedidos.fallarEn = 'listarPagina';

      await tester.tap(find.text('Ver pedidos más antiguos'));
      await tester.pumpAndSettle();

      expect(
        find.text('No pudimos traer más pedidos. Inténtalo de nuevo.'),
        findsOneWidget,
      );
      pedidos.fallarEn = null;
      await tester.tap(find.text('Ver pedidos más antiguos'));
      await tester.pumpAndSettle();
      expect(find.text('Ver pedidos más antiguos'), findsNothing);
    });

    testWidgets('busca en la base de datos por número exacto o por cliente, '
        'tras terminar de escribir', (tester) async {
      final pedidos = await montar(tester);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Entregados (1)'));
      await tester.pumpAndSettle();
      final antes = pedidos.paginas.length;

      await tester.enterText(find.byType(TextField), '#10');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.enterText(find.byType(TextField), '#1041');
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(pedidos.paginas.sublist(antes), ['entregados 0+50 n=1041 c=']);
      expect(
        find.descendant(
          of: find.byType(TablaPanel),
          matching: find.text('#1041'),
        ),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextField), 'roble');
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(pedidos.paginas.last, 'entregados 0+50 n=null c=c1');
      expect(find.text('#1041'), findsOneWidget);

      await tester.tap(find.byTooltip('Quitar búsqueda'));
      await tester.pumpAndSettle();
      expect(pedidos.paginas.last, 'entregados 0+50 -');
    });

    testWidgets('desde la ficha de un cliente llega buscando sus pedidos', (
      tester,
    ) async {
      final pedidos = await montar(tester);

      ProviderScope.containerOf(tester.element(find.byType(PedidosScreen)))
          .read(busquedaPorAbrirProvider.notifier)
          .buscar('Bodega El Roble');
      await tester.pumpAndSettle();

      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text,
        'Bodega El Roble',
      );
      expect(pedidos.paginas.last, 'porConfirmar 0+50 n=null c=c1');
    });
  });
}
