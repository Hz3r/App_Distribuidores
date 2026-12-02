import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:panel_web/src/features/pedidos/data/pedidos_repositorio_supabase.dart';
import 'package:panel_web/src/features/pedidos/domain/comprobantes.dart';
import 'package:panel_web/src/features/pedidos/domain/pedidos_en_vivo.dart';
import 'package:panel_web/src/features/pedidos/domain/pedidos_repositorio.dart';
import 'package:panel_web/src/features/pedidos/presentation/comprobantes_pago.dart';
import 'package:panel_web/src/features/pedidos/presentation/pedido_detalle.dart';
import 'package:panel_web/src/features/pedidos/presentation/pedidos_providers.dart';
import 'package:panel_web/src/features/pedidos/presentation/pedidos_screen.dart';
import 'package:panel_web/src/shared/widgets/etiqueta.dart';

import '../soporte/dobles_clientes.dart';
import '../soporte/dobles_en_vivo.dart';
import '../soporte/dobles_pedidos.dart';
import '../soporte/montar.dart';

/// El pedido #1041 (entregado, a crédito, faltan S/ 60.00) tiene un
/// comprobante en revisión por S/ 60.00.
PedidosDoble pedidosConComprobante({
  EstadoPedido estado = EstadoPedido.entregado,
  int saldo = 6000,
  int monto = 6000,
}) => PedidosDoble(
  pedidos: [
    pedido('a', numero: 1043),
    pedido(
      'c',
      numero: 1041,
      estado: estado,
      condicion: CondicionPago.credito,
      saldo: saldo,
    ),
  ],
  pagos: {
    'c': [pago('pg1', pedidoId: 'c')],
  },
  comprobantes: [
    comprobante('cp1', pedidoId: 'c', monto: monto, operacion: '123456'),
  ],
);

Future<PedidosDoble> montar(
  WidgetTester tester, {
  PedidosDoble? pedidos,
  AvisosDoble? avisos,
  RolMembresia rol = RolMembresia.admin,
  Size tamano = const Size(1440, 900),
}) async {
  final doble = pedidos ?? pedidosConComprobante();
  await montarSeccion(
    tester,
    const PedidosScreen(),
    pedidos: doble,
    avisos: avisos,
    clientes: ClientesDoble(
      clientes: [cliente('c1', nombre: 'Bodega El Roble')],
    ),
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

/// Abre el pedido #1041 desde el aviso de comprobantes por revisar.
Future<void> abrirDesdeElAviso(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, 'Revisar'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Bodega El Roble · pedido #1041'));
  await tester.pumpAndSettle();
}

Finder etiqueta(String texto) => find.widgetWithText(Etiqueta, texto);

void main() {
  group('reglas', () {
    test('el que espera revisión va primero y después, del más nuevo al más '
        'antiguo', () {
      final ordenados = ordenarComprobantes([
        comprobante(
          'viejo',
          pedidoId: 'c',
          estado: EstadoComprobante.rechazado,
          creadoEn: ahoraDePrueba.subtract(const Duration(days: 2)),
        ),
        comprobante(
          'aprobado',
          pedidoId: 'c',
          estado: EstadoComprobante.aprobado,
          creadoEn: ahoraDePrueba.subtract(const Duration(days: 1)),
        ),
        comprobante(
          'pendiente',
          pedidoId: 'c',
          creadoEn: ahoraDePrueba.subtract(const Duration(days: 3)),
        ),
      ]);

      expect(ordenados.map((c) => c.id), ['pendiente', 'aprobado', 'viejo']);
    });

    test('se propone lo que dijo la bodega, sin pasar de lo que falta', () {
      final avisado = comprobante('cp', pedidoId: 'c', monto: 6000);

      expect(montoPropuesto(avisado, pedido('c', saldo: 10000)), 6000);
      expect(montoPropuesto(avisado, pedido('c', saldo: 2500)), 2500);
    });

    test('solo se aprueba uno en revisión de un pedido con saldo y sin '
        'cancelar', () {
      final enRevision = comprobante('cp', pedidoId: 'c');

      expect(sePuedeAprobar(enRevision, pedido('c')), isTrue);
      expect(sePuedeAprobar(enRevision, pedido('c', saldo: 0)), isFalse);
      expect(
        sePuedeAprobar(enRevision, pedido('c', estado: EstadoPedido.cancelado)),
        isFalse,
      );
      expect(
        sePuedeAprobar(
          enRevision.copyWith(estado: EstadoComprobante.rechazado),
          pedido('c'),
        ),
        isFalse,
      );
    });

    test('lee la fila con su pedido embebido; sin pedido la descarta', () {
      final fila = {
        'id': 'cp1',
        'distribuidor_id': 'd1',
        'pedido_id': 'c',
        'cliente_id': 'c1',
        'monto_centimos': 6000,
        'metodo': 'billetera_digital',
        'numero_operacion': '123456',
        'imagen_ruta': 'd1/c1/cp1.jpg',
        'estado': 'pendiente',
        'creado_en': '2026-11-24T15:00:00Z',
        'pedido': {
          'numero': 1041,
          'estado': 'listo_recojo',
          'saldo_pendiente_centimos': 6000,
        },
      };

      final porRevisar = porRevisarDesde(fila)!;
      expect(porRevisar.numeroPedido, 1041);
      expect(porRevisar.estadoPedido, EstadoPedido.listoRecojo);
      expect(porRevisar.saldoPendienteCentimos, 6000);
      expect(porRevisar.comprobante.metodo, MetodoPago.billeteraDigital);
      expect(porRevisar.comprobante.numeroOperacion, '123456');

      expect(porRevisarDesde({...fila, 'pedido': null}), isNull);
    });

    test('los fallos de la revisión se explican con sus palabras', () {
      expect(
        mensajeDeComprobante(
          const ErrorPedidos(MotivoErrorPedidos.estadoNoPermite),
        ),
        contains('ya fue revisado'),
      );
      expect(
        mensajeDeComprobante(
          const ErrorPedidos(MotivoErrorPedidos.datoInvalido),
        ),
        contains('mayor a lo que falta cobrar'),
      );
      // Lo demás, igual que el resto de pedidos.
      expect(
        mensajeDeComprobante(const ErrorPedidos(MotivoErrorPedidos.sinPermiso)),
        mensajeDePedidos(const ErrorPedidos(MotivoErrorPedidos.sinPermiso)),
      );
    });
  });

  testWidgets('Pedidos avisa cuántos hay por revisar y lleva al pedido, en su '
      'etapa', (tester) async {
    await montar(tester);

    expect(find.text('1 comprobante de pago por revisar'), findsOneWidget);
    // Se abre en "Por confirmar": el pedido del comprobante está en otra.
    expect(find.text('#1041'), findsNothing);

    await tester.tap(find.widgetWithText(FilledButton, 'Revisar'));
    await tester.pumpAndSettle();
    expect(find.text('Comprobantes por revisar'), findsOneWidget);
    expect(find.textContaining('S/ 60.00 por Yape o Plin · '), findsOneWidget);

    await tester.tap(find.text('Bodega El Roble · pedido #1041'));
    await tester.pumpAndSettle();

    expect(find.text('Comprobantes por revisar'), findsNothing);
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Entregados (1)'))
          .selected,
      isTrue,
    );
    expect(find.text('Pedido #1041'), findsOneWidget);
    // En la fila, "Por revisar" reemplaza al estado de pago; y en el detalle
    // está el comprobante con sus datos.
    expect(etiqueta('Por revisar'), findsNWidgets(2));
    expect(etiqueta('Pago parcial'), findsOneWidget);
    expect(find.text('S/ 60.00 por Yape o Plin'), findsOneWidget);
    expect(find.text('N.º de operación: 123456'), findsOneWidget);
  });

  testWidgets('sin comprobantes por revisar no hay aviso ni cambia la lista', (
    tester,
  ) async {
    await montar(
      tester,
      pedidos: PedidosDoble(pedidos: [pedido('a', numero: 1043)]),
    );

    expect(find.byType(AvisoComprobantes), findsOneWidget);
    expect(find.textContaining('por revisar'), findsNothing);
    expect(etiqueta('Sin pagar'), findsOneWidget);
    await tester.tap(find.text('#1043'));
    await tester.pumpAndSettle();
    expect(find.text('Comprobantes que envió el cliente'), findsNothing);
  });

  testWidgets('confirmar el pago: recuerda revisar la cuenta, no deja pasarse '
      'del saldo y lo registra', (tester) async {
    final pedidos = await montar(tester);
    await abrirDesdeElAviso(tester);

    await tocar(tester, find.widgetWithText(FilledButton, 'Confirmar pago'));
    expect(
      find.text(
        'Tu cliente avisó que pagó S/ 60.00 por Yape o Plin (operación '
        '123456). Antes de confirmar, revisa en tu cuenta que el dinero '
        'llegó.',
      ),
      findsOneWidget,
    );
    expect(find.text('Pedido #1041. Falta cobrar S/ 60.00.'), findsOneWidget);
    final monto = find.widgetWithText(TextFormField, 'Monto que llegó');
    expect(
      find.descendant(of: monto, matching: find.text('60.00')),
      findsOneWidget,
    );

    final confirmar = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(FilledButton, 'Confirmar pago'),
    );
    await tester.enterText(monto, '60.01');
    await tester.tap(confirmar);
    await tester.pump();
    expect(find.text('Máximo S/ 60.00: es lo que falta.'), findsOneWidget);
    expect(pedidos.llamadas, isEmpty);

    await tester.enterText(monto, '60');
    await tester.tap(confirmar);
    await tester.pumpAndSettle();

    // Sin corregir el monto, vale el del comprobante.
    expect(pedidos.llamadas, ['aprobarComprobante cp1 monto=null']);
    expect(find.text('Pago confirmado.'), findsOneWidget);
    expect(find.textContaining('por revisar'), findsNothing);
    expect(etiqueta('Confirmado'), findsOneWidget);
    expect(etiqueta('Por revisar'), findsNothing);
    expect(find.text('Cobrado S/ 100.00 · falta S/ 0.00'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Confirmar pago'), findsNothing);
  });

  testWidgets('si llegó otra cantidad, se confirma con el monto corregido', (
    tester,
  ) async {
    final pedidos = await montar(tester);
    await abrirDesdeElAviso(tester);

    await tocar(tester, find.widgetWithText(FilledButton, 'Confirmar pago'));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Monto que llegó'),
      '45,50',
    );
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Confirmar pago'),
      ),
    );
    await tester.pumpAndSettle();

    expect(pedidos.llamadas, ['aprobarComprobante cp1 monto=4550']);
    expect(find.text('Cobrado S/ 85.50 · falta S/ 14.50'), findsOneWidget);
  });

  testWidgets('si la bodega avisó más de lo que falta, se propone el saldo', (
    tester,
  ) async {
    await montar(tester, pedidos: pedidosConComprobante(saldo: 2500));
    await abrirDesdeElAviso(tester);

    await tocar(tester, find.widgetWithText(FilledButton, 'Confirmar pago'));

    expect(
      find.descendant(
        of: find.widgetWithText(TextFormField, 'Monto que llegó'),
        matching: find.text('25.00'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('rechazar exige un motivo, que queda a la vista', (tester) async {
    final pedidos = await montar(tester);
    await abrirDesdeElAviso(tester);

    await tocar(
      tester,
      find.widgetWithText(OutlinedButton, 'Rechazar comprobante'),
    );
    final rechazar = find.widgetWithText(FilledButton, 'Rechazar comprobante');
    await tester.tap(rechazar);
    await tester.pump();
    expect(find.text('Escribe el motivo.'), findsOneWidget);
    expect(pedidos.llamadas, isEmpty);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Motivo (lo verá tu cliente)'),
      'No llegó el pago',
    );
    await tester.tap(rechazar);
    await tester.pumpAndSettle();

    expect(pedidos.llamadas, ['rechazarComprobante cp1 No llegó el pago']);
    expect(find.text('Comprobante rechazado.'), findsOneWidget);
    expect(find.textContaining('por revisar'), findsNothing);
    expect(etiqueta('Rechazado'), findsOneWidget);
    expect(find.text('Motivo: No llegó el pago'), findsOneWidget);
    // El pedido sigue debiendo lo mismo.
    expect(find.text('Cobrado S/ 40.00 · falta S/ 60.00'), findsOneWidget);
    expect(
      find.widgetWithText(OutlinedButton, 'Rechazar comprobante'),
      findsNothing,
    );
  });

  testWidgets('si otro ya lo revisó, lo dice y vuelve a leer', (tester) async {
    final pedidos = await montar(tester);
    await abrirDesdeElAviso(tester);
    pedidos
      ..fallarEn = 'aprobarComprobante'
      ..motivo = MotivoErrorPedidos.estadoNoPermite;

    await tocar(tester, find.widgetWithText(FilledButton, 'Confirmar pago'));
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Confirmar pago'),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Este comprobante ya fue revisado o el pedido ya no admite cobros. '
        'Actualiza para ver cómo quedó.',
      ),
      findsOneWidget,
    );
    expect(find.text('Pago confirmado.'), findsNothing);
  });

  testWidgets('de un pedido cancelado solo se puede rechazar', (tester) async {
    await montar(
      tester,
      pedidos: pedidosConComprobante(estado: EstadoPedido.cancelado),
    );
    await abrirDesdeElAviso(tester);

    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Cancelados (1)'))
          .selected,
      isTrue,
    );
    expect(
      find.text(
        'El pedido está cancelado: solo puedes rechazar este comprobante.',
      ),
      findsOneWidget,
    );
    expect(find.widgetWithText(FilledButton, 'Confirmar pago'), findsNothing);
    expect(
      find.widgetWithText(OutlinedButton, 'Rechazar comprobante'),
      findsOneWidget,
    );
  });

  testWidgets('el vendedor también revisa los comprobantes', (tester) async {
    await montar(tester, rol: RolMembresia.vendedor);
    await abrirDesdeElAviso(tester);

    expect(find.widgetWithText(FilledButton, 'Confirmar pago'), findsOneWidget);
    expect(
      find.widgetWithText(OutlinedButton, 'Rechazar comprobante'),
      findsOneWidget,
    );
  });

  testWidgets('la foto se pide con su ruta y se abre en grande al tocarla', (
    tester,
  ) async {
    final pedidos = await montar(tester);
    await abrirDesdeElAviso(tester);

    expect(pedidos.fotosPedidas, ['d1/c1/cp1.jpg']);

    await tocar(tester, find.byTooltip('Ver la foto del comprobante'));
    expect(find.text('Comprobante de S/ 60.00'), findsOneWidget);
    expect(find.text('Yape o Plin · operación 123456'), findsOneWidget);

    await tester.tap(find.byTooltip('Cerrar la foto'));
    await tester.pumpAndSettle();
    expect(find.text('Comprobante de S/ 60.00'), findsNothing);
    expect(find.text('Pedido #1041'), findsOneWidget);
  });

  testWidgets('un comprobante que llega aparece solo, sin actualizar', (
    tester,
  ) async {
    final avisos = AvisosDoble();
    final pedidos = await montar(
      tester,
      avisos: avisos,
      pedidos: PedidosDoble(pedidos: [pedido('a', numero: 1043, saldo: 10000)]),
    );
    expect(find.textContaining('por revisar'), findsNothing);
    await tester.tap(find.text('#1043'));
    await tester.pumpAndSettle();

    pedidos.comprobantes = [comprobante('cp9', pedidoId: 'a', monto: 10000)];
    avisos.emitir(const ComprobanteCambiado('a'));
    await tester.pumpAndSettle();

    expect(find.text('1 comprobante de pago por revisar'), findsOneWidget);
    expect(find.text('S/ 100.00 por Yape o Plin'), findsOneWidget);
    expect(etiqueta('Por revisar'), findsNWidgets(2));
  });

  testWidgets('en tablet el aviso abre el pedido en una ventana', (
    tester,
  ) async {
    await montar(tester, tamano: const Size(760, 900));

    expect(find.text('1 comprobante de pago por revisar'), findsOneWidget);
    await abrirDesdeElAviso(tester);

    expect(find.text('Pedido #1041'), findsOneWidget);
    expect(find.text('S/ 60.00 por Yape o Plin'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('en celular el aviso, la lista y la revisión entran en la '
      'pantalla', (tester) async {
    final pedidos = await montar(tester, tamano: const Size(360, 780));

    expect(find.text('1 comprobante de pago por revisar'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.widgetWithText(FilledButton, 'Revisar'));
    await tester.pumpAndSettle();
    expect(find.text('Bodega El Roble · pedido #1041'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Bodega El Roble · pedido #1041'));
    await tester.pumpAndSettle();
    // El pedido ocupa la pantalla, con el comprobante y sus dos botones.
    expect(tester.getSize(find.byType(PedidoDetalle)).width, 360);
    expect(find.text('S/ 60.00 por Yape o Plin'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tocar(tester, find.widgetWithText(FilledButton, 'Confirmar pago'));
    expect(tester.takeException(), isNull);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Confirmar pago'),
      ),
    );
    await tester.pumpAndSettle();

    expect(pedidos.llamadas, ['aprobarComprobante cp1 monto=null']);
    expect(tester.takeException(), isNull);
  });
}
