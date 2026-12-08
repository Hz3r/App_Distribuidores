import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:panel_web/src/features/clientes/domain/clientes_repositorio.dart';
import 'package:panel_web/src/features/clientes/presentation/clientes_screen.dart';
import 'package:panel_web/src/shared/widgets/tabla_panel.dart';

import '../soporte/dobles_clientes.dart';
import '../soporte/dobles_pedidos.dart';
import '../soporte/dobles_reportes.dart';
import '../soporte/hora_lima.dart';
import '../soporte/montar.dart';

ClientesDoble clientesDemo() => ClientesDoble(
  clientes: [
    cliente(
      'c1',
      nombre: 'Bodega El Roble',
      documento: '20601234567',
      telefono: '987654321',
      direccion: 'Av. Los Olivos 123',
      limiteCentimos: 500000,
      plazoDias: 15,
    ),
    cliente('c2', nombre: 'Licorería La Esquina'),
    cliente('c3', nombre: 'Minimarket Sol'),
    cliente('c4', nombre: 'Tienda Vieja', activo: false),
  ],
  personas: [persona('c1', nombre: 'Rosa Quispe')],
  invitaciones: [invitacion('i2', clienteId: 'c2')],
);

/// El Roble compró dos veces en noviembre (S/ 200 en total); La Esquina,
/// una vez hace 40 días (S/ 50, en octubre). Todo cobrado.
PedidosDoble comprasDemo() => PedidosDoble(
  pedidos: [
    pedido('a', numero: 12, clienteId: 'c1', total: 12000, saldo: 0),
    pedido(
      'b',
      numero: 11,
      clienteId: 'c1',
      total: 8000,
      saldo: 0,
      creadoEn: enLima(2026, 11, 3, 9),
    ),
    pedido(
      'c',
      numero: 10,
      clienteId: 'c2',
      total: 5000,
      saldo: 0,
      creadoEn: enLima(2026, 10, 16, 9),
    ),
  ],
);

Finder campoCon(String etiqueta) =>
    find.widgetWithText(TextFormField, etiqueta);

/// Abre el menú de acciones de [negocio] y toca [opcion].
Future<void> elegirAccion(
  WidgetTester tester,
  String negocio,
  String opcion,
) async {
  await tester.tap(find.byTooltip('Acciones de $negocio'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(opcion));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('lista los clientes con su encargado, lo que compran y si ya '
      'entran a la app', (tester) async {
    await montarSeccion(
      tester,
      const ClientesScreen(),
      clientes: clientesDemo(),
      pedidos: comprasDemo(),
    );

    expect(find.text('4 negocios registrados.'), findsOneWidget);
    expect(find.byType(SliverTablaPanel), findsOneWidget);
    expect(find.text('Bodega El Roble'), findsOneWidget);
    expect(find.text('RUC 20601234567'), findsOneWidget);
    expect(find.text('Rosa Quispe'), findsOneWidget);
    expect(find.text('987654321'), findsOneWidget);
    // Último pedido y compras del año.
    expect(find.text('COMPRAS 2026'), findsOneWidget);
    expect(find.text('Hoy'), findsOneWidget);
    expect(find.text('Hace 40 días'), findsOneWidget);
    expect(find.text('S/ 200.00'), findsOneWidget);
    expect(find.text('S/ 50.00'), findsOneWidget);

    expect(find.text('Ya entra'), findsOneWidget);
    expect(find.text('Invitado'), findsOneWidget);
    expect(find.text('Inactivo'), findsOneWidget);
    // "Sin invitar" sale en la fila de Minimarket Sol y en el filtro.
    expect(find.text('Sin invitar'), findsOneWidget);
    expect(find.text('Sin invitar (1)'), findsOneWidget);
  });

  testWidgets('los indicadores resumen quién compra y cuánto', (tester) async {
    await montarSeccion(
      tester,
      const ClientesScreen(),
      clientes: clientesDemo(),
      pedidos: comprasDemo(),
    );

    String valorDe(String etiqueta) {
      final tarjeta = find.ancestor(
        of: find.text(etiqueta),
        matching: find.byType(InkWell),
      );
      final textos = tester.widgetList<Text>(
        find.descendant(of: tarjeta.first, matching: find.byType(Text)),
      );
      return textos.elementAt(1).data!;
    }

    // Solo El Roble compró en los últimos 30 días.
    expect(valorDe('Clientes activos'), '1');
    // La Esquina tiene un código sin usar.
    expect(valorDe('Invitaciones pendientes'), '1');
    // Noviembre: S/ 200 en 2 pedidos; octubre: S/ 50 en 1.
    expect(valorDe('Ticket promedio'), 'S/ 100.00');
    expect(find.text('100% vs octubre'), findsOneWidget);
    // La Esquina y Minimarket Sol; el inactivo no cuenta.
    expect(valorDe('Sin comprar +30 días'), '2');
    expect(find.text('Oportunidad de reactivar.'), findsOneWidget);
  });

  testWidgets('solo se ofrece invitar a quien todavía no entra', (
    tester,
  ) async {
    await montarSeccion(
      tester,
      const ClientesScreen(),
      clientes: clientesDemo(),
    );

    Future<void> abrir(String negocio) async {
      await tester.tap(find.byTooltip('Acciones de $negocio'));
      await tester.pumpAndSettle();
    }

    Future<void> cerrar() async {
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
    }

    await abrir('Minimarket Sol');
    expect(find.text('Invitar a la app'), findsOneWidget);
    await cerrar();

    // La Esquina ya tiene un código.
    await abrir('Licorería La Esquina');
    expect(find.text('Dar otro código'), findsOneWidget);
    await cerrar();

    await abrir('Bodega El Roble');
    expect(find.text('Ver ficha'), findsOneWidget);
    expect(find.text('Editar'), findsOneWidget);
    expect(find.text('Invitar a la app'), findsNothing);
    expect(find.text('Dar otro código'), findsNothing);
  });

  testWidgets('en celular cada cliente es una tarjeta con su nombre y la '
      'página se desplaza entera', (tester) async {
    await montarSeccion(
      tester,
      const ClientesScreen(),
      clientes: clientesDemo(),
      pedidos: comprasDemo(),
      tamano: const Size(390, 800),
    );

    expect(find.byType(SliverTablaPanel), findsNothing);
    // Un solo desplazamiento vertical: el de la página.
    final pagina = find.byType(CustomScrollView);
    expect(pagina, findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Licorería La Esquina'),
      200,
      scrollable: find
          .descendant(of: pagina, matching: find.byType(Scrollable))
          .first,
    );
    expect(find.text('Bodega El Roble'), findsOneWidget);
    expect(find.text('RUC 20601234567 · Rosa Quispe'), findsOneWidget);
    expect(find.text('Último pedido'), findsWidgets);
    expect(find.text('Compras 2026'), findsWidgets);
    expect(find.text('S/ 200.00'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Exportar descarga el Excel de los clientes que se ven', (
    tester,
  ) async {
    final exportador = ExportadorDoble();
    await montarSeccion(
      tester,
      const ClientesScreen(),
      clientes: clientesDemo(),
      pedidos: comprasDemo(),
      exportador: exportador,
    );

    await tester.tap(find.widgetWithText(ChoiceChip, 'Ya entran (1)'));
    await tester.pump();
    await tester.tap(find.text('Exportar'));
    await tester.pumpAndSettle();

    expect(exportador.llamadas, ['clientes 2026 Bodega El Roble']);
    expect(find.text('Se descargó el Excel de clientes.'), findsOneWidget);
  });

  testWidgets('si se cancela al guardar el Excel, no dice que se descargó', (
    tester,
  ) async {
    final exportador = ExportadorDoble()..cancelar = true;
    await montarSeccion(
      tester,
      const ClientesScreen(),
      clientes: clientesDemo(),
      pedidos: comprasDemo(),
      exportador: exportador,
    );

    await tester.tap(find.text('Exportar'));
    await tester.pumpAndSettle();

    expect(exportador.llamadas, hasLength(1));
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('si el Excel no se puede generar, lo avisa', (tester) async {
    await montarSeccion(
      tester,
      const ClientesScreen(),
      clientes: clientesDemo(),
      exportador: ExportadorDoble()..fallar = true,
    );

    await tester.tap(find.text('Exportar'));
    await tester.pumpAndSettle();

    expect(
      find.text('No pudimos generar el archivo. Inténtalo de nuevo.'),
      findsOneWidget,
    );
  });

  testWidgets('filtrar por estado y buscar', (tester) async {
    await montarSeccion(
      tester,
      const ClientesScreen(),
      clientes: clientesDemo(),
    );

    await tester.tap(find.widgetWithText(ChoiceChip, 'Inactivos (1)'));
    await tester.pump();
    expect(find.text('Tienda Vieja'), findsOneWidget);
    expect(find.text('Bodega El Roble'), findsNothing);

    await tester.enterText(find.byType(TextField), 'roble');
    await tester.pump();
    expect(find.text('Ningún cliente coincide'), findsOneWidget);

    await tester.tap(find.text('Quitar filtros'));
    await tester.pump();
    expect(find.text('Bodega El Roble'), findsOneWidget);
    expect(find.text('Tienda Vieja'), findsOneWidget);
  });

  testWidgets('sin clientes invita a registrar el primero', (tester) async {
    await montarSeccion(
      tester,
      const ClientesScreen(),
      clientes: ClientesDoble(),
    );

    expect(find.text('Aún no tienes clientes'), findsOneWidget);
    expect(find.text('Nuevo cliente'), findsOneWidget);
  });

  testWidgets('si la lectura falla lo dice y Reintentar vuelve a leer', (
    tester,
  ) async {
    final clientes = clientesDemo()..fallarEn = 'listarClientes';
    await montarSeccion(tester, const ClientesScreen(), clientes: clientes);

    expect(find.text('No pudimos cargar esta sección'), findsOneWidget);

    clientes.fallarEn = null;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(find.text('Bodega El Roble'), findsOneWidget);
  });

  testWidgets('crear un cliente con crédito: valida y guarda límite y '
      'plazo', (tester) async {
    final clientes = clientesDemo();
    await montarSeccion(tester, const ClientesScreen(), clientes: clientes);

    await tester.tap(find.text('Nuevo cliente'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Crear cliente'));
    await tester.pump();
    expect(find.text('Escribe el nombre del negocio.'), findsOneWidget);
    expect(clientes.llamadas, isEmpty);

    await tester.enterText(campoCon('Nombre del negocio'), 'Bodega Nueva');
    await tester.enterText(campoCon('RUC o DNI (opcional)'), '1234');
    await tester.tap(find.text('Puede comprar a crédito'));
    await tester.pump();
    await tester.tap(find.text('Crear cliente'));
    await tester.pump();
    expect(find.text('DNI de 8 cifras o RUC de 11.'), findsOneWidget);
    expect(find.text('Escribe un monto mayor a 0.'), findsOneWidget);
    expect(find.text('Mínimo 1 día.'), findsOneWidget);

    await tester.enterText(campoCon('RUC o DNI (opcional)'), '45678901');
    await tester.enterText(campoCon('Tope de deuda'), '1,500');
    await tester.enterText(campoCon('Plazo para pagar'), '7');
    await tester.tap(find.text('Crear cliente'));
    await tester.pumpAndSettle();

    expect(clientes.llamadas, [
      'crearCliente d1 Bodega Nueva doc=45678901 activo=true '
          'credito=150000/7d',
    ]);
    expect(clientes.lecturasClientes, 2);
    expect(find.text('Cliente creado.'), findsOneWidget);
  });

  testWidgets('editar: quitar el crédito y desactivar', (tester) async {
    final clientes = clientesDemo();
    await montarSeccion(tester, const ClientesScreen(), clientes: clientes);

    await elegirAccion(tester, 'Bodega El Roble', 'Editar');
    expect(find.text('Editar cliente'), findsOneWidget);

    await tester.tap(find.text('Puede comprar a crédito'));
    await tester.pump();
    await tester.ensureVisible(find.text('Activo'));
    await tester.tap(find.text('Activo'));
    await tester.pump();
    await tester.tap(find.text('Guardar cambios'));
    await tester.pumpAndSettle();

    expect(clientes.llamadas, [
      'actualizarCliente c1 Bodega El Roble doc=20601234567 activo=false '
          'credito=no',
    ]);
  });

  testWidgets('el vendedor crea clientes pero no toca el crédito', (
    tester,
  ) async {
    final clientes = clientesDemo();
    await montarSeccion(
      tester,
      const ClientesScreen(),
      clientes: clientes,
      rol: RolMembresia.vendedor,
    );

    await tester.tap(find.text('Nuevo cliente'));
    await tester.pumpAndSettle();
    expect(find.text('Puede comprar a crédito'), findsNothing);
    expect(
      find.text('Compra al contado. El crédito lo habilita el administrador.'),
      findsOneWidget,
    );

    await tester.enterText(campoCon('Nombre del negocio'), 'Bodega Nueva');
    await tester.tap(find.text('Crear cliente'));
    await tester.pumpAndSettle();

    expect(clientes.llamadas, [
      'crearCliente d1 Bodega Nueva doc= activo=true credito=no-tocar',
    ]);
  });

  testWidgets('si guardar falla por permiso, lo explica sin cerrar', (
    tester,
  ) async {
    final clientes = clientesDemo()
      ..fallarEn = 'actualizarCliente'
      ..motivo = MotivoErrorClientes.sinPermiso;
    await montarSeccion(tester, const ClientesScreen(), clientes: clientes);

    await elegirAccion(tester, 'Minimarket Sol', 'Editar');
    await tester.tap(find.text('Guardar cambios'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Tu cuenta no puede hacer este cambio. Pídeselo al administrador.',
      ),
      findsOneWidget,
    );
    expect(find.text('Editar cliente'), findsOneWidget);
  });

  testWidgets('invitar: genera el código, lo muestra y el cliente pasa a '
      'Invitado', (tester) async {
    final clientes = clientesDemo();
    await montarSeccion(tester, const ClientesScreen(), clientes: clientes);

    await elegirAccion(tester, 'Minimarket Sol', 'Invitar a la app');
    expect(find.text('Invitar a la app'), findsOneWidget);
    // El cliente ya viene elegido.
    expect(find.text('Minimarket Sol'), findsNWidgets(2));

    await tester.tap(find.text('Generar código'));
    await tester.pumpAndSettle();

    expect(clientes.llamadas, ['crearInvitacion d1 c3 7d']);
    expect(find.text('Código generado'), findsOneWidget);
    expect(find.text('ABCD2345'), findsOneWidget);
    expect(
      find.text('Sirve una sola vez · vence el 2 dic 2026'),
      findsOneWidget,
    );

    await tester.tap(find.text('Listo'));
    await tester.pumpAndSettle();

    expect(find.text('Invitado'), findsNWidgets(2));
    await tester.tap(find.byTooltip('Acciones de Minimarket Sol'));
    await tester.pumpAndSettle();
    expect(find.text('Dar otro código'), findsOneWidget);
  });
}
