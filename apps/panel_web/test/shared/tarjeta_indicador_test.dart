import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:panel_web/src/config/tema_panel.dart';
import 'package:panel_web/src/shared/widgets/etiqueta.dart';
import 'package:panel_web/src/shared/widgets/tarjeta_indicador.dart';

final naranja = PaletaPanel.desde(primario: '#C2410C', secundario: '#5B21B6');

Future<void> montar(WidgetTester tester, TarjetaIndicador tarjeta) =>
    tester.pumpWidget(
      MaterialApp(
        theme: temaPanel(naranja),
        home: Scaffold(body: tarjeta),
      ),
    );

/// Color del recuadro y del ícono de la tarjeta.
(Color?, Color?) coloresDelIcono(WidgetTester tester) {
  final icono = tester.widget<Icon>(find.byIcon(Icons.trending_up_rounded));
  final recuadro = tester.widget<Container>(
    find
        .ancestor(
          of: find.byIcon(Icons.trending_up_rounded),
          matching: find.byType(Container),
        )
        .first,
  );
  return ((recuadro.decoration as BoxDecoration?)?.color, icono.color);
}

void main() {
  testWidgets('sin un estado, el ícono lleva los colores de la marca', (
    tester,
  ) async {
    await montar(
      tester,
      const TarjetaIndicador(
        etiqueta: 'Ventas',
        valor: 'S/ 10.00',
        icono: Icons.trending_up_rounded,
        detalle: Text('detalle'),
      ),
    );

    expect(coloresDelIcono(tester), (naranja.primario100, naranja.primario700));
  });

  testWidgets('con un estado, el ícono lleva el color de ese estado', (
    tester,
  ) async {
    await montar(
      tester,
      const TarjetaIndicador(
        etiqueta: 'Agotados',
        valor: '3',
        icono: Icons.trending_up_rounded,
        tono: TonoEtiqueta.peligro,
        detalle: Text('detalle'),
      ),
    );

    expect(coloresDelIcono(tester), (
      ColoresPanel.peligro100,
      ColoresPanel.peligro500,
    ));
  });
}
