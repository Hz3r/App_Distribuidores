import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:panel_web/src/shared/widgets/campos_en_fila.dart';

void main() {
  Future<void> montar(WidgetTester tester, double ancho) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: ancho,
              child: const CamposEnFila(
                campos: [
                  TextField(decoration: InputDecoration(labelText: 'Marca')),
                  TextField(decoration: InputDecoration(labelText: 'SKU')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Rect campo(WidgetTester tester, String etiqueta) =>
      tester.getRect(find.widgetWithText(TextField, etiqueta));

  testWidgets('con espacio los campos van lado a lado y se reparten el ancho', (
    tester,
  ) async {
    await montar(tester, 600);

    final marca = campo(tester, 'Marca');
    final sku = campo(tester, 'SKU');
    expect(sku.top, marca.top);
    expect(sku.left, marca.right + 12);
    expect(sku.width, marca.width);
    expect(sku.right, 600);
  });

  testWidgets('en un ancho de celular van uno debajo del otro, a todo el '
      'ancho', (tester) async {
    await montar(tester, anchoFormularioAngosto - 1);

    final marca = campo(tester, 'Marca');
    final sku = campo(tester, 'SKU');
    expect(marca.width, anchoFormularioAngosto - 1);
    expect(sku.width, anchoFormularioAngosto - 1);
    expect(sku.top, marca.bottom + 12);
  });

  testWidgets('justo en el límite siguen lado a lado', (tester) async {
    await montar(tester, anchoFormularioAngosto);

    expect(campo(tester, 'SKU').top, campo(tester, 'Marca').top);
  });
}
