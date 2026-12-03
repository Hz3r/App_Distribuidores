import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:panel_web/src/config/tema_panel.dart';
import 'package:panel_web/src/shared/widgets/selector_buscable.dart';

const _licores = [
  'Ron',
  'Pisco',
  'Whisky',
  'Cerveza',
  'Vino',
  'Gin',
  'Vodka',
  'Añejo',
];

Future<List<String?>> _montar(
  WidgetTester tester, {
  Size tamano = const Size(1000, 800),
  List<String> nombres = _licores,
  String? valor,
  AccionSelector? accion,
}) async {
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final elegidos = <String?>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: temaPanel(),
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 320,
            child: SelectorBuscable<String>(
              etiqueta: 'Categoría',
              valor: valor,
              accion: accion,
              opciones: [
                const OpcionSelector(valor: null, texto: 'Sin categoría'),
                for (final n in nombres) OpcionSelector(valor: n, texto: n),
              ],
              alCambiar: elegidos.add,
            ),
          ),
        ),
      ),
    ),
  );
  return elegidos;
}

Finder get _lista => find.byType(OpcionesSelector<String>);

void main() {
  testWidgets('la lista se abre debajo del campo y con su mismo ancho', (
    tester,
  ) async {
    await _montar(tester);

    await tester.tap(find.byType(SelectorBuscable<String>));
    await tester.pumpAndSettle();

    final campo = tester.getRect(find.byType(SelectorBuscable<String>));
    final lista = tester.getRect(_lista);
    expect(lista.left, campo.left);
    expect(lista.width, campo.width);
    expect(lista.top, greaterThanOrEqualTo(campo.bottom));
    // No se sale de la pantalla.
    expect(lista.bottom, lessThanOrEqualTo(800));
  });

  testWidgets('elegir una opción la muestra en el campo y avisa', (
    tester,
  ) async {
    final elegidos = await _montar(tester);

    await tester.tap(find.byType(SelectorBuscable<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pisco'));
    await tester.pumpAndSettle();

    expect(elegidos, ['Pisco']);
    expect(_lista, findsNothing);
    expect(find.text('Pisco'), findsOneWidget);
  });

  testWidgets('con muchas opciones se busca sin que importen las tildes', (
    tester,
  ) async {
    final elegidos = await _montar(tester);

    await tester.tap(find.byType(SelectorBuscable<String>));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'anejo');
    await tester.pump();

    expect(find.text('Añejo'), findsOneWidget);
    expect(find.text('Ron'), findsNothing);

    await tester.enterText(find.byType(TextField), 'tequila');
    await tester.pump();
    expect(find.text('Nada coincide con «tequila».'), findsOneWidget);

    // Enter elige la primera coincidencia.
    await tester.enterText(find.byType(TextField), 'vo');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(elegidos, ['Vodka']);
  });

  testWidgets('con pocas opciones no hay buscador', (tester) async {
    await _montar(tester, nombres: const ['Ron', 'Pisco']);

    await tester.tap(find.byType(SelectorBuscable<String>));
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsNothing);
    expect(find.text('Ron'), findsOneWidget);
  });

  testWidgets('la acción del pie cierra la lista sin cambiar el valor', (
    tester,
  ) async {
    var tocada = 0;
    final elegidos = await _montar(
      tester,
      valor: 'Ron',
      accion: AccionSelector(texto: 'Nueva categoría', alTocar: () => tocada++),
    );

    await tester.tap(find.byType(SelectorBuscable<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nueva categoría'));
    await tester.pumpAndSettle();

    expect(tocada, 1);
    expect(elegidos, isEmpty);
    expect(_lista, findsNothing);
  });

  testWidgets('tocar fuera cierra la lista sin elegir', (tester) async {
    final elegidos = await _montar(tester, valor: 'Ron');

    await tester.tap(find.byType(SelectorBuscable<String>));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(_lista, findsNothing);
    expect(elegidos, isEmpty);
  });

  testWidgets('en celular se abre como hoja inferior, a todo el ancho', (
    tester,
  ) async {
    final elegidos = await _montar(tester, tamano: const Size(390, 844));

    await tester.tap(find.byType(SelectorBuscable<String>));
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsOneWidget);
    expect(tester.getRect(_lista).width, 390);
    // El título repite la etiqueta: el campo queda tapado por la hoja.
    expect(find.text('Categoría'), findsNWidgets(2));

    await tester.tap(find.text('Whisky'));
    await tester.pumpAndSettle();
    expect(elegidos, ['Whisky']);
  });
}
