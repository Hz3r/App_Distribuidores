import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:panel_web/src/config/tema_panel.dart';
import 'package:panel_web/src/features/configuracion/presentation/vista_previa_panel.dart';

/// Primer recuadro pintado con [color].
Finder pintadoCon(Color color) => find.byWidgetPredicate(
  (w) =>
      (w is Container && (w.decoration as BoxDecoration?)?.color == color) ||
      (w is ColoredBox && w.color == color),
);

Future<void> montar(WidgetTester tester, String primario, String secundario) =>
    tester.pumpWidget(
      MaterialApp(
        theme: temaPanel(),
        home: Scaffold(
          body: Center(
            child: VistaPreviaPanel(
              nombre: 'Licores del Norte',
              logo: null,
              colorPrimario: primario,
              colorSecundario: secundario,
            ),
          ),
        ),
      ),
    );

void main() {
  testWidgets('muestra el menú, la opción elegida y el botón con los tonos '
      'que usará el panel', (tester) async {
    await montar(tester, '#15803D', '#F2A900');
    final paleta = PaletaPanel.desde(
      primario: '#15803D',
      secundario: '#F2A900',
    );

    expect(pintadoCon(paleta.primario900), findsWidgets);
    expect(pintadoCon(paleta.primario700), findsWidgets);
    expect(pintadoCon(paleta.primario500), findsWidgets);
    expect(pintadoCon(paleta.acentoSobreOscuro), findsWidgets);
    expect(find.text('Licores del Norte'), findsOneWidget);
    expect(find.text('Nuevo pedido'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('^Vista previa de tu panel')),
      findsOneWidget,
    );
  });

  testWidgets('con una marca clara, el texto del botón es oscuro', (
    tester,
  ) async {
    await montar(tester, '#FACC15', '#14B8A6');

    expect(
      tester.widget<Text>(find.text('Nuevo pedido')).style?.color,
      ColoresPanel.neutro900,
    );
    expect(tester.takeException(), isNull);
  });
}
