import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:panel_web/src/features/clientes/domain/clientes_repositorio.dart';
import 'package:panel_web/src/features/invitaciones/presentation/invitaciones_screen.dart';
import 'package:panel_web/src/shared/widgets/selector_buscable.dart';
import 'package:panel_web/src/shared/widgets/tabla_panel.dart';

import '../soporte/dobles_clientes.dart';
import '../soporte/montar.dart';

ClientesDoble clientesDemo() => ClientesDoble(
  clientes: [
    cliente('c1', nombre: 'Bodega El Roble'),
    cliente('c2', nombre: 'Licorería La Esquina'),
    cliente('c3', nombre: 'Tienda Vieja', activo: false),
  ],
  invitaciones: [
    invitacion('v', clienteId: 'c2', codigo: 'DEMA2345'),
    invitacion('u', clienteId: 'c1', codigo: 'USAD2222', usada: true),
    invitacion(
      'x',
      clienteId: 'c1',
      codigo: 'VENC3333',
      venceEn: ahoraDePrueba.subtract(const Duration(days: 3)),
    ),
    invitacion('r', clienteId: 'c3', codigo: 'ANUL4444', revocada: true),
  ],
);

/// Captura lo que la pantalla copia al portapapeles.
List<String> escucharPortapapeles(WidgetTester tester) {
  final copiados = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (llamada) async {
      if (llamada.method == 'Clipboard.setData') {
        copiados.add((llamada.arguments as Map)['text'] as String);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return copiados;
}

/// Abre el menú "más acciones" del código y toca [opcion].
Future<void> elegirEnMenu(
  WidgetTester tester,
  String codigo,
  String opcion,
) async {
  await tester.tap(find.byTooltip('Más acciones de $codigo'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(opcion));
  await tester.pumpAndSettle();
}

Finder enTabla(String texto) => find.descendant(
  of: find.byType(SliverTablaPanel),
  matching: find.text(texto),
);

Finder selectorCliente() =>
    find.widgetWithText(SelectorBuscable<String>, 'Cliente');

void main() {
  testWidgets('lista los códigos con su cliente, su vencimiento, su estado '
      'y la acción que toca', (tester) async {
    await montarSeccion(
      tester,
      const InvitacionesScreen(),
      clientes: clientesDemo(),
    );

    expect(enTabla('DEMA2345'), findsOneWidget);
    expect(enTabla('Licorería La Esquina'), findsOneWidget);
    // Tres de los cuatro vencen el mismo día; el vencido, antes.
    expect(enTabla('2 dic 2026'), findsNWidgets(3));
    expect(enTabla('22 nov 2026'), findsOneWidget);
    expect(find.text('Vigente'), findsOneWidget);
    expect(find.text('Usada'), findsOneWidget);
    expect(find.text('Vencida'), findsOneWidget);
    expect(find.text('Anulada'), findsOneWidget);
    expect(find.text('Todas (4)'), findsOneWidget);
    expect(find.text('Vigentes (1)'), findsOneWidget);

    // Vigente: reenviar el mensaje (y, en el menú, copiar o anular).
    expect(find.text('Copiar mensaje'), findsOneWidget);
    expect(find.byTooltip('Más acciones de DEMA2345'), findsOneWidget);
    // Usada: ver al cliente que ya entró.
    expect(find.text('Ver cliente'), findsOneWidget);
    // Vencida: renovar. La anulada es de un cliente inactivo: no se ofrece.
    expect(find.text('Renovar'), findsOneWidget);
  });

  testWidgets('filtrar por estado; un estado sin códigos deja volver a '
      'todas', (tester) async {
    final clientes = clientesDemo()
      ..invitaciones = [invitacion('v', clienteId: 'c2', codigo: 'DEMA2345')];
    await montarSeccion(tester, const InvitacionesScreen(), clientes: clientes);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Usadas (0)'));
    await tester.pump();
    expect(find.text('No hay códigos en este estado'), findsOneWidget);

    await tester.tap(find.text('Ver todas'));
    await tester.pump();
    expect(find.text('DEMA2345'), findsOneWidget);
  });

  testWidgets('copiar deja el código o el mensaje en el portapapeles y '
      'avisa', (tester) async {
    final copiados = escucharPortapapeles(tester);
    await montarSeccion(
      tester,
      const InvitacionesScreen(),
      clientes: clientesDemo(),
    );

    await elegirEnMenu(tester, 'DEMA2345', 'Copiar código');
    expect(copiados, ['DEMA2345']);
    expect(find.text('Código copiado.'), findsOneWidget);

    await tester.tap(find.text('Copiar mensaje'));
    await tester.pump();
    expect(copiados.last, contains('DEMA2345'));
    expect(copiados.last, contains('Distribuidor d1'));
    expect(copiados.last, contains('Vence el 2 dic 2026'));
  });

  testWidgets('anular pide confirmación; conservar no hace nada', (
    tester,
  ) async {
    final clientes = clientesDemo();
    await montarSeccion(tester, const InvitacionesScreen(), clientes: clientes);

    await elegirEnMenu(tester, 'DEMA2345', 'Anular código');
    expect(
      find.textContaining('El código DEMA2345 de Licorería La Esquina'),
      findsOneWidget,
    );

    await tester.tap(find.text('Conservar código'));
    await tester.pumpAndSettle();
    expect(clientes.llamadas, isEmpty);

    await elegirEnMenu(tester, 'DEMA2345', 'Anular código');
    await tester.tap(find.widgetWithText(FilledButton, 'Anular código'));
    await tester.pumpAndSettle();

    expect(clientes.llamadas, ['revocarInvitacion v']);
    expect(clientes.lecturasInvitaciones, 2);
    expect(find.text('Código anulado.'), findsOneWidget);
  });

  testWidgets('si el código ya fue usado, anular lo explica', (tester) async {
    final clientes = clientesDemo()
      ..fallarEn = 'revocarInvitacion'
      ..motivo = MotivoErrorClientes.invitacionUsada;
    await montarSeccion(tester, const InvitacionesScreen(), clientes: clientes);

    await elegirEnMenu(tester, 'DEMA2345', 'Anular código');
    await tester.tap(find.widgetWithText(FilledButton, 'Anular código'));
    await tester.pumpAndSettle();

    expect(
      find.text('Ese código ya fue usado, así que no se puede anular.'),
      findsOneWidget,
    );
  });

  testWidgets('el formulario exige elegir cliente, ofrece solo los activos '
      'y genera el código con la vigencia elegida', (tester) async {
    final copiados = escucharPortapapeles(tester);
    final clientes = clientesDemo();
    await montarSeccion(tester, const InvitacionesScreen(), clientes: clientes);

    // En escritorio el formulario está a la vista: no hay botón aparte.
    expect(find.text('Nueva invitación'), findsOneWidget);
    await tester.tap(find.text('Generar código'));
    await tester.pump();
    expect(find.text('Elige un cliente.'), findsOneWidget);
    expect(clientes.llamadas, isEmpty);

    await tester.tap(selectorCliente());
    await tester.pumpAndSettle();
    // "Tienda Vieja" sigue en la tabla, pero no entre las opciones.
    expect(
      find.descendant(
        of: find.byType(OpcionesSelector<String>),
        matching: find.text('Tienda Vieja'),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byType(OpcionesSelector<String>),
        matching: find.text('Licorería La Esquina'),
      ),
      findsWidgets,
    );
    await tester.tap(find.text('Bodega El Roble').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('7 días'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15 días').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Generar código'));
    await tester.pumpAndSettle();

    expect(clientes.llamadas, ['crearInvitacion d1 c1 15d']);
    // En la tarjeta del código y, ya releída, en la tabla.
    expect(find.text('CÓDIGO GENERADO'), findsOneWidget);
    expect(find.text('ABCD2345'), findsNWidgets(2));
    expect(find.text('Bodega El Roble · vence el 10 dic 2026'), findsOneWidget);

    await tester.tap(find.text('Mensaje para WhatsApp'));
    await tester.pump();
    expect(copiados.single, contains('ABCD2345'));
    expect(copiados.single, contains('Distribuidor d1'));
    expect(copiados.single, contains('Vence el 10 dic 2026'));

    await tester.tap(find.byTooltip('Ocultar el código generado'));
    await tester.pump();
    expect(find.text('CÓDIGO GENERADO'), findsNothing);
  });

  testWidgets('cliente nuevo: lo registra con su nombre y le genera el '
      'código', (tester) async {
    final clientes = clientesDemo();
    await montarSeccion(tester, const InvitacionesScreen(), clientes: clientes);

    await tester.tap(find.text('Cliente nuevo'));
    await tester.pump();
    await tester.tap(find.text('Generar código'));
    await tester.pump();
    expect(find.text('Escribe el nombre del negocio.'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nombre del negocio'),
      'Bodega Nueva',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Celular del encargado (opcional)'),
      '999888777',
    );
    await tester.tap(find.text('Generar código'));
    await tester.pumpAndSettle();

    expect(clientes.llamadas, [
      'crearCliente d1 Bodega Nueva doc=null activo=true credito=no-tocar',
      'crearInvitacion d1 c-nuevo 7d',
    ]);
    expect(find.text('Bodega Nueva · vence el 2 dic 2026'), findsOneWidget);
    expect(enTabla('Bodega Nueva'), findsOneWidget);
    // El formulario queda listo para otro, de vuelta en "Ya registrado".
    expect(selectorCliente(), findsOneWidget);
    expect(
      find.widgetWithText(TextFormField, 'Nombre del negocio'),
      findsNothing,
    );
  });

  testWidgets('si el código falla tras registrar al cliente, queda elegido '
      'y no se registra dos veces', (tester) async {
    final clientes = clientesDemo()..fallarEn = 'crearInvitacion';
    await montarSeccion(tester, const InvitacionesScreen(), clientes: clientes);

    await tester.tap(find.text('Cliente nuevo'));
    await tester.pump();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nombre del negocio'),
      'Bodega Nueva',
    );
    await tester.tap(find.text('Generar código'));
    await tester.pumpAndSettle();

    expect(
      find.text('No pudimos guardar. Revisa tu conexión e inténtalo de nuevo.'),
      findsOneWidget,
    );
    // Vuelve a "Ya registrado" con el cliente recién creado elegido.
    expect(selectorCliente(), findsOneWidget);
    expect(
      find.descendant(
        of: selectorCliente(),
        matching: find.text('Bodega Nueva'),
      ),
      findsWidgets,
    );

    clientes.fallarEn = null;
    await tester.tap(find.text('Generar código'));
    await tester.pumpAndSettle();

    expect(clientes.llamadas, [
      'crearCliente d1 Bodega Nueva doc=null activo=true credito=no-tocar',
      'crearInvitacion d1 c-nuevo 7d',
    ]);
    expect(find.text('CÓDIGO GENERADO'), findsOneWidget);
  });

  testWidgets('renovar genera otro código para el mismo cliente', (
    tester,
  ) async {
    final clientes = clientesDemo();
    await montarSeccion(tester, const InvitacionesScreen(), clientes: clientes);

    await tester.tap(find.text('Renovar'));
    await tester.pumpAndSettle();

    expect(clientes.llamadas, ['crearInvitacion d1 c1 7d']);
    expect(
      find.text('Código nuevo para Bodega El Roble: ABCD2345.'),
      findsOneWidget,
    );
    expect(find.text('CÓDIGO GENERADO'), findsOneWidget);
  });

  testWidgets('sin códigos ni clientes, el formulario permite registrar al '
      'primero', (tester) async {
    await montarSeccion(
      tester,
      const InvitacionesScreen(),
      clientes: ClientesDoble(),
    );

    expect(find.text('Aún no generaste códigos'), findsOneWidget);
    // No hay a quién elegir: va directo a "cliente nuevo".
    expect(find.text('Ya registrado'), findsNothing);
    expect(
      find.widgetWithText(TextFormField, 'Nombre del negocio'),
      findsOneWidget,
    );
  });

  testWidgets('si la lectura falla lo dice y Reintentar vuelve a leer', (
    tester,
  ) async {
    final clientes = clientesDemo()..fallarEn = 'listarInvitaciones';
    await montarSeccion(tester, const InvitacionesScreen(), clientes: clientes);

    expect(find.text('No pudimos cargar esta sección'), findsOneWidget);

    clientes.fallarEn = null;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('DEMA2345'), findsOneWidget);
  });

  testWidgets('en tablet la tabla usa todo el ancho y el formulario se abre '
      'con un botón', (tester) async {
    await montarSeccion(
      tester,
      const InvitacionesScreen(),
      clientes: clientesDemo(),
      tamano: const Size(1000, 800),
    );

    expect(find.byType(SliverTablaPanel), findsOneWidget);
    expect(find.text('Generar código'), findsNothing);
    expect(
      find.widgetWithText(FilledButton, 'Nueva invitación'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('en celular cada código es una tarjeta y el formulario se '
      'abre en una ventana', (tester) async {
    final clientes = clientesDemo();
    await montarSeccion(
      tester,
      const InvitacionesScreen(),
      clientes: clientes,
      tamano: const Size(390, 1400),
    );

    expect(find.byType(SliverTablaPanel), findsNothing);
    expect(find.text('DEMA2345'), findsOneWidget);
    expect(find.text('Licorería La Esquina'), findsOneWidget);
    expect(
      find.text('Creado 23 nov 2026 · vence 2 dic 2026'),
      findsNWidgets(3),
    );
    expect(find.text('Copiar mensaje'), findsOneWidget);
    expect(find.text('Renovar'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.widgetWithText(FilledButton, 'Nueva invitación'));
    await tester.pumpAndSettle();
    await tester.tap(selectorCliente());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bodega El Roble').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Generar código'));
    await tester.pumpAndSettle();

    expect(clientes.llamadas, ['crearInvitacion d1 c1 7d']);
    // La ventana se cierra y el código queda arriba de la lista.
    expect(find.text('Generar código'), findsNothing);
    expect(find.text('CÓDIGO GENERADO'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la ventana del formulario se puede cancelar', (tester) async {
    final clientes = clientesDemo();
    await montarSeccion(
      tester,
      const InvitacionesScreen(),
      clientes: clientes,
      tamano: const Size(390, 800),
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Nueva invitación'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(find.text('Generar código'), findsNothing);
    expect(clientes.llamadas, isEmpty);
  });
}
