import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:panel_web/src/shared/widgets/ajustar_imagen_dialogo.dart';

/// Imagen de 400 × 200: mitad izquierda roja, mitad derecha azul.
Future<ui.Image> rojaYAzul() async {
  final grabador = ui.PictureRecorder();
  ui.Canvas(grabador)
    ..drawRect(
      const Rect.fromLTWH(0, 0, 200, 200),
      ui.Paint()..color = const Color(0xFFFF0000),
    )
    ..drawRect(
      const Rect.fromLTWH(200, 0, 200, 200),
      ui.Paint()..color = const Color(0xFF0000FF),
    );
  final dibujo = grabador.endRecording();
  return dibujo.toImage(400, 200);
}

Future<Uint8List> comoPng(ui.Image imagen) async =>
    (await imagen.toByteData(format: ui.ImageByteFormat.png))!.buffer
        .asUint8List();

/// Color (0xAARRGGBB) del píxel (x, y) de un PNG.
Future<int> pixel(Uint8List png, int x, int y) async {
  final imagen = await decodificarImagen(png);
  final datos = (await imagen.toByteData())!;
  final i = (y * imagen.width + x) * 4;
  final r = datos.getUint8(i);
  final g = datos.getUint8(i + 1);
  final b = datos.getUint8(i + 2);
  final a = datos.getUint8(i + 3);
  imagen.dispose();
  return (a << 24) | (r << 16) | (g << 8) | b;
}

bool esRojo(int c) => (c >> 16 & 0xFF) > 200 && (c & 0xFF) < 60;
bool esAzul(int c) => (c & 0xFF) > 200 && (c >> 16 & 0xFF) < 60;
bool esBlanco(int c) => (c & 0xFFFFFF) == 0xFFFFFF;

void main() {
  group('cálculo del encuadre', () {
    test('recortar: la imagen cubre el cuadro por su lado corto', () {
      // 400 × 200 en un cuadro de 100: el alto manda.
      expect(escalaDe(Encuadre.inicial, 400, 200, 100), 0.5);
      const doble = Encuadre(
        modo: ModoAjuste.recortar,
        zoom: 2,
        desplazamiento: Offset.zero,
      );
      expect(escalaDe(doble, 400, 200, 100), 1);
    });

    test('completa: la imagen entra entera por su lado largo', () {
      const completa = Encuadre(
        modo: ModoAjuste.completa,
        zoom: 3,
        desplazamiento: Offset.zero,
      );
      expect(escalaDe(completa, 400, 200, 100), 0.25);
    });

    test('limitar no deja bordes vacíos al recortar', () {
      // 400 × 200 a escala 0.5 = 200 × 100 en un cuadro de 100.
      expect(limitar(const Offset(30, 10), 400, 200, 0.5, 100), Offset.zero);
      expect(
        limitar(const Offset(-500, -50), 400, 200, 0.5, 100),
        const Offset(-100, 0),
      );
      expect(centrado(400, 200, 0.5, 100), const Offset(-50, 0));
    });
  });

  group('imagen exportada', () {
    testWidgets(
      'recortar al centro: cuadrada de 800, mitad roja y mitad azul',
      (tester) async {
        await tester.runAsync(() async {
          final original = await rojaYAzul();
          final encuadre = Encuadre(
            modo: ModoAjuste.recortar,
            zoom: 1,
            desplazamiento: centrado(400, 200, 320 / 200, 320),
          );
          final png = await exportarEncuadre(original, encuadre, lado: 320);

          final resultado = await decodificarImagen(png);
          expect(resultado.width, ladoImagenFinal);
          expect(resultado.height, ladoImagenFinal);
          resultado.dispose();
          expect(esRojo(await pixel(png, 100, 400)), isTrue);
          expect(esAzul(await pixel(png, 700, 400)), isTrue);
          original.dispose();
        });
      },
    );

    testWidgets('recortar movida a la izquierda: solo se ve el rojo', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final original = await rojaYAzul();
        final png = await exportarEncuadre(
          original,
          const Encuadre(
            modo: ModoAjuste.recortar,
            zoom: 1,
            desplazamiento: Offset.zero,
          ),
          lado: 320,
        );

        expect(esRojo(await pixel(png, 50, 400)), isTrue);
        expect(esRojo(await pixel(png, 750, 400)), isTrue);
        original.dispose();
      });
    });

    testWidgets('completa: entera y centrada, con blanco arriba y abajo', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final original = await rojaYAzul();
        final png = await exportarEncuadre(
          original,
          const Encuadre(
            modo: ModoAjuste.completa,
            zoom: 1,
            desplazamiento: Offset.zero,
          ),
          lado: 320,
        );

        expect(esBlanco(await pixel(png, 400, 50)), isTrue);
        expect(esBlanco(await pixel(png, 400, 750)), isTrue);
        expect(esRojo(await pixel(png, 100, 400)), isTrue);
        expect(esAzul(await pixel(png, 700, 400)), isTrue);
        original.dispose();
      });
    });
  });

  group('ventana', () {
    Future<Uint8List?> abrirYElegir(
      WidgetTester tester,
      Future<void> Function() acciones,
    ) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final png = (await tester.runAsync(
        () async => comoPng(await rojaYAzul()),
      ))!;
      Uint8List? resultado;
      var cerrada = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () async {
                  resultado = await AjustarImagenDialogo.mostrar(context, png);
                  cerrada = true;
                },
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );
      await tester.runAsync(() async {
        await tester.tap(find.text('Abrir'));
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await tester.pumpAndSettle();
      expect(find.text('Ajusta la foto'), findsOneWidget);

      await acciones();
      for (var i = 0; i < 20 && !cerrada; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(cerrada, isTrue);
      return resultado;
    }

    testWidgets('Usar esta foto devuelve un PNG cuadrado', (tester) async {
      final resultado = await abrirYElegir(tester, () async {
        await tester.tap(find.text('Completa'));
        await tester.pump();
        expect(
          find.text('La foto se ve entera, sobre fondo blanco.'),
          findsOneWidget,
        );
        await tester.tap(find.text('Usar esta foto'));
      });

      expect(resultado, isNotNull);
      await tester.runAsync(() async {
        final imagen = await decodificarImagen(resultado!);
        expect(imagen.width, ladoImagenFinal);
        expect(imagen.height, ladoImagenFinal);
        imagen.dispose();
      });
    });

    testWidgets('Cancelar no devuelve nada', (tester) async {
      final resultado = await abrirYElegir(tester, () async {
        await tester.tap(find.text('Cancelar'));
      });

      expect(resultado, isNull);
    });
  });
}
