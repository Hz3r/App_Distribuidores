import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:panel_web/src/config/tema_panel.dart';
import 'package:panel_web/src/features/configuracion/domain/validaciones.dart';

double contrasteDe(Color a, Color b) => contraste(a.toARGB32(), b.toARGB32());

const blanco = Color(0xFFFFFFFF);

/// Marcas de prueba: naranja con morado (la de Licores del Norte en DEV),
/// amarillo claro y azul marino casi negro.
final naranja = PaletaPanel.desde(primario: '#C2410C', secundario: '#5B21B6');
final amarillo = PaletaPanel.desde(primario: '#FACC15', secundario: '#14B8A6');
final marino = PaletaPanel.desde(primario: '#0B1F3A', secundario: '#F2A900');

void main() {
  group('paleta del panel según la marca', () {
    test('con el azul y el turquesa del panel sale la paleta de siempre', () {
      expect(
        PaletaPanel.desde(primario: '#1F6FEB', secundario: '#14B8A6'),
        PaletaPanel.porDefecto,
      );
      expect(PaletaPanel.porDefecto.primario900, const Color(0xFF0B2A5B));
      expect(PaletaPanel.porDefecto.primario100, const Color(0xFFE6EFFD));
    });

    test('el color principal elegido es el de botones y enlaces, tal cual', () {
      expect(naranja.primario500, const Color(0xFFC2410C));
      expect(naranja.acento500, const Color(0xFF5B21B6));
    });

    test('los tonos conservan el matiz del color elegido', () {
      final matiz = HSLColor.fromColor(naranja.primario500).hue;
      for (final tono in [
        naranja.primario900,
        naranja.primario700,
        naranja.primario300,
        naranja.primario100,
        naranja.primario50,
      ]) {
        expect(HSLColor.fromColor(tono).hue, closeTo(matiz, 3));
      }
    });

    test('el menú queda oscuro aunque el color elegido sea claro: el texto '
        'blanco y el gris del menú se leen', () {
      for (final paleta in [naranja, amarillo, marino]) {
        expect(
          contrasteDe(blanco, paleta.primario700),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrasteDe(ColoresPanel.neutro300, paleta.primario900),
          greaterThanOrEqualTo(4.5),
        );
        // El fondo del menú es más oscuro que la opción elegida.
        expect(
          paleta.primario900.computeLuminance(),
          lessThanOrEqualTo(paleta.primario700.computeLuminance()),
        );
      }
    });

    test('los fondos suaves quedan claros aunque el color sea muy oscuro', () {
      for (final paleta in [naranja, amarillo, marino]) {
        expect(paleta.primario100.computeLuminance(), greaterThan(0.8));
        expect(paleta.primario50.computeLuminance(), greaterThan(0.9));
        // Sobre el fondo suave se escribe con el tono oscuro.
        expect(
          contrasteDe(paleta.primario700, paleta.primario100),
          greaterThanOrEqualTo(4.5),
        );
      }
    });

    test('el texto sobre el color principal es blanco si se lee y casi negro '
        'si no', () {
      expect(naranja.sobrePrimario, blanco);
      expect(marino.sobrePrimario, blanco);
      expect(amarillo.sobrePrimario, ColoresPanel.neutro900);
    });

    test('en el menú, un color secundario oscuro se aclara hasta leerse', () {
      // Morado sobre el marrón oscuro del menú no se leería.
      expect(naranja.acentoSobreOscuro, isNot(naranja.acento500));
      expect(
        contrasteDe(naranja.acentoSobreOscuro, naranja.primario900),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        HSLColor.fromColor(naranja.acentoSobreOscuro).hue,
        closeTo(HSLColor.fromColor(naranja.acento500).hue, 3),
      );
    });

    test('en el menú, un color secundario que ya se lee no cambia', () {
      expect(marino.acentoSobreOscuro, marino.acento500);
      expect(
        PaletaPanel.porDefecto.acentoSobreOscuro,
        PaletaPanel.porDefecto.acento500,
      );
    });

    test('enlaces e íconos sobre blanco usan el color elegido si se lee', () {
      expect(naranja.primarioTexto, naranja.primario500);
      expect(marino.primarioTexto, marino.primario500);
      expect(
        PaletaPanel.porDefecto.primarioTexto,
        PaletaPanel.porDefecto.primario500,
      );
    });

    test('enlaces e íconos sobre blanco usan el tono oscuro si el color '
        'elegido es muy claro', () {
      expect(amarillo.primarioTexto, amarillo.primario700);
      expect(contrasteDe(amarillo.primarioTexto, blanco), greaterThan(4.5));
    });

    test('un color mal guardado no rompe el panel: usa el de siempre', () {
      final rota = PaletaPanel.desde(primario: 'naranja', secundario: '');
      expect(rota, PaletaPanel.porDefecto);

      final media = PaletaPanel.desde(primario: '#C2410C', secundario: 'x');
      expect(media.primario500, const Color(0xFFC2410C));
      expect(media.acento500, PaletaPanel.porDefecto.acento500);
    });

    test('se arma con la marca guardada del distribuidor', () {
      const marca = ConfigTema(
        colorPrimario: '#C2410C',
        colorSecundario: '#5B21B6',
      );
      expect(PaletaPanel.deMarca(marca), naranja);
    });
  });

  group('tema del panel', () {
    test('sin marca usa la paleta de siempre', () {
      final tema = temaPanel();
      expect(tema.extension<PaletaPanel>(), PaletaPanel.porDefecto);
      expect(tema.colorScheme.primary, const Color(0xFF1F6FEB));
      expect(tema.colorScheme.onPrimary, blanco);
    });

    test('con la marca, botones y selección toman sus colores', () {
      final tema = temaPanel(amarillo);
      expect(tema.extension<PaletaPanel>(), amarillo);
      expect(tema.colorScheme.primary, const Color(0xFFFACC15));
      expect(tema.colorScheme.onPrimary, ColoresPanel.neutro900);
      expect(tema.colorScheme.secondary, amarillo.acento500);
      expect(tema.colorScheme.secondaryContainer, amarillo.primario100);
      expect(tema.colorScheme.onSecondaryContainer, amarillo.primario700);
    });

    test('con una marca clara, los botones sin relleno llevan el tono que '
        'se lee', () {
      final tema = temaPanel(amarillo);
      const sinEstado = <WidgetState>{};

      expect(
        tema.textButtonTheme.style?.foregroundColor?.resolve(sinEstado),
        amarillo.primario700,
      );
      expect(
        tema.outlinedButtonTheme.style?.foregroundColor?.resolve(sinEstado),
        amarillo.primario700,
      );
      expect(
        tema.outlinedButtonTheme.style?.side?.resolve(sinEstado)?.color,
        amarillo.primario700,
      );
      expect(
        tema.inputDecorationTheme.focusedBorder?.borderSide.color,
        amarillo.primario700,
      );
    });

    test(
      'con una marca que se lee, los botones sin relleno llevan su color',
      () {
        final tema = temaPanel(naranja);

        expect(
          tema.textButtonTheme.style?.foregroundColor?.resolve(<WidgetState>{}),
          naranja.primario500,
        );
      },
    );
  });
}
