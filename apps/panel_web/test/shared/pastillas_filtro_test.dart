import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:panel_web/src/config/tema_panel.dart';
import 'package:panel_web/src/shared/widgets/pastillas_filtro.dart';

void main() {
  testWidgets('en una fila, tocar una pastilla la corre hacia el centro y '
      'deja ver la siguiente', (tester) async {
    tester.view.physicalSize = const Size(390, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    const nombres = ['Todos', 'Ron', 'Pisco', 'Whisky', 'Cerveza', 'Vino'];
    var elegida = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: temaPanel(),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => PastillasFiltro(
              enUnaFila: true,
              pastillas: [
                for (final (i, nombre) in nombres.indexed)
                  PastillaFiltro(
                    texto: nombre,
                    seleccionada: elegida == i,
                    alTocar: () => setState(() => elegida = i),
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    final fila = tester.state<ScrollableState>(find.byType(Scrollable));
    expect(fila.position.pixels, 0);
    // La última no cabe en la pantalla.
    expect(tester.getRect(find.text('Vino')).right, greaterThan(390));

    await tester.tap(find.text('Whisky'));
    await tester.pumpAndSettle();

    expect(elegida, 3);
    expect(fila.position.pixels, greaterThan(0));
    expect(tester.getRect(find.text('Cerveza')).right, lessThanOrEqualTo(390));
  });
}
