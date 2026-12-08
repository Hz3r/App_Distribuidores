import 'dart:math' as math;

import 'package:core/core.dart';
import 'package:material_ui/material_ui.dart';

import '../features/configuracion/domain/validaciones.dart';

/// Colores de la marca del distribuidor en el panel. Salen de los dos
/// colores que guarda en Configuración → Marca (`config_tema`): el principal
/// tiñe el menú, los botones, los enlaces y los fondos suaves; el secundario,
/// los detalles que destacan.
///
/// Los colores de estado (éxito, aviso, peligro, información) y los grises
/// no son de la marca: siguen en `ColoresPanel`.
///
/// Se lee con [PaletaPanel.de]; la pone en el tema `temaPanel`.
@immutable
class PaletaPanel extends ThemeExtension<PaletaPanel> {
  const PaletaPanel({
    required this.primario900,
    required this.primario700,
    required this.primario500,
    required this.primario300,
    required this.primario100,
    required this.primario50,
    required this.sobrePrimario,
    required this.acento500,
    required this.acentoSobreOscuro,
  });

  /// Paleta a partir de dos colores `#RRGGBB`. Uno que no se puede leer se
  /// reemplaza por el de [porDefecto]: la base no revisa el JSON de la marca
  /// y el panel no debe romperse por eso.
  factory PaletaPanel.desde({
    required String primario,
    required String secundario,
  }) {
    final base = _colorDe(primario) ?? porDefecto.primario500;
    final acento = _colorDe(secundario) ?? porDefecto.acento500;

    // Con el azul del diseño, sus tonos afinados a mano.
    if (base == porDefecto.primario500) {
      return acento == porDefecto.acento500
          ? porDefecto
          : porDefecto._con(
              acento500: acento,
              acentoSobreOscuro: _legibleSobre(acento, porDefecto.primario900),
            );
    }

    final hsl = HSLColor.fromColor(base);
    Color tono(double luz) => hsl.withLightness(luz).toColor();

    // La opción elegida del menú lleva texto blanco; el fondo del menú,
    // texto gris claro. Se oscurecen hasta que ambos se lean.
    final primario700 = _oscurecerHasta(
      tono(math.min(hsl.lightness * 0.56, 0.32)),
      contra: _blanco,
      minimo: contrasteMinimo,
    );
    final primario900 = _oscurecerHasta(
      tono(
        math.min(
          hsl.lightness * 0.385,
          HSLColor.fromColor(primario700).lightness * 0.7,
        ),
      ),
      contra: _grisDelMenu,
      minimo: contrasteMinimo,
    );

    return PaletaPanel(
      primario900: primario900,
      primario700: primario700,
      primario500: base,
      primario300: tono(0.82),
      primario100: tono(0.947),
      primario50: tono(0.975),
      sobrePrimario: Color(textoSobre(base.toARGB32())),
      acento500: acento,
      acentoSobreOscuro: _legibleSobre(acento, primario900),
    );
  }

  /// Paleta de la marca guardada de un distribuidor.
  factory PaletaPanel.deMarca(ConfigTema marca) => PaletaPanel.desde(
    primario: marca.colorPrimario,
    secundario: marca.colorSecundario,
  );

  /// La del tema en uso. Fuera de un tema del panel, [porDefecto].
  static PaletaPanel de(BuildContext context) =>
      Theme.of(context).extension<PaletaPanel>() ?? porDefecto;

  /// "Corporate Blue", la paleta del diseño (mismas variables que Figma).
  /// Es la de las pantallas sin distribuidor: ingreso y elección de negocio.
  static const porDefecto = PaletaPanel(
    primario900: Color(0xFF0B2A5B),
    primario700: Color(0xFF123E84),
    primario500: Color(0xFF1F6FEB),
    primario300: Color(0xFFA9C8F8),
    primario100: Color(0xFFE6EFFD),
    primario50: Color(0xFFF3F7FE),
    sobrePrimario: _blanco,
    acento500: Color(0xFF14B8A6),
    acentoSobreOscuro: Color(0xFF14B8A6),
  );

  /// Fondo del menú lateral. Siempre oscuro.
  final Color primario900;

  /// Opción elegida del menú y texto sobre los fondos suaves. Siempre
  /// oscuro: el texto blanco se lee encima.
  final Color primario700;

  /// El color principal tal como lo eligió el distribuidor: botones,
  /// enlaces, íconos y selección.
  final Color primario500;

  /// El principal como texto, enlace o ícono sobre blanco: el elegido si se
  /// lee; si es muy claro, [primario700].
  Color get primarioTexto => _contraste(primario500, _blanco) >= contrasteMinimo
      ? primario500
      : primario700;

  /// Tono claro en el que terminan las barras con degradado.
  final Color primario300;

  /// Fondo suave de avisos, avatares y opciones elegidas.
  final Color primario100;

  /// Fondo todavía más suave: filas elegidas y recuadros.
  final Color primario50;

  /// Texto e íconos sobre [primario500]: blanco o casi negro, el que mejor
  /// se lea.
  final Color sobrePrimario;

  /// El color secundario tal como se eligió, para fondos claros.
  final Color acento500;

  /// El secundario dentro del menú: el mismo, aclarado si hace falta para
  /// leerse sobre [primario900].
  final Color acentoSobreOscuro;

  /// Barras verticales de los gráficos: color pleno en la base y más claro
  /// hacia la punta.
  LinearGradient get degradadoBarraVertical => LinearGradient(
    begin: Alignment.bottomCenter,
    end: Alignment.topCenter,
    colors: [primario500, primario300],
  );

  /// Fondo de las páginas, detrás de las tarjetas: el tono suave arriba que
  /// se va aclarando hasta el gris del fondo.
  LinearGradient get fondoDePagina => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      primario100,
      Color.lerp(primario100, _grisDeFondo, 0.5)!,
      _grisDeFondo,
    ],
    stops: const [0, 0.45, 1],
  );

  PaletaPanel _con({
    required Color acento500,
    required Color acentoSobreOscuro,
  }) => PaletaPanel(
    primario900: primario900,
    primario700: primario700,
    primario500: primario500,
    primario300: primario300,
    primario100: primario100,
    primario50: primario50,
    sobrePrimario: sobrePrimario,
    acento500: acento500,
    acentoSobreOscuro: acentoSobreOscuro,
  );

  @override
  PaletaPanel copyWith() => this;

  /// Sin transición: la marca cambia de golpe al guardarla.
  @override
  PaletaPanel lerp(PaletaPanel? other, double t) =>
      other == null || t < 0.5 ? this : other;

  @override
  bool operator ==(Object other) =>
      other is PaletaPanel &&
      other.primario900 == primario900 &&
      other.primario700 == primario700 &&
      other.primario500 == primario500 &&
      other.primario300 == primario300 &&
      other.primario100 == primario100 &&
      other.primario50 == primario50 &&
      other.sobrePrimario == sobrePrimario &&
      other.acento500 == acento500 &&
      other.acentoSobreOscuro == acentoSobreOscuro;

  @override
  int get hashCode => Object.hash(
    primario900,
    primario700,
    primario500,
    primario300,
    primario100,
    primario50,
    sobrePrimario,
    acento500,
    acentoSobreOscuro,
  );
}

const _blanco = Color(0xFFFFFFFF);

/// Texto de las opciones no elegidas del menú (`ColoresPanel.neutro300`).
const _grisDelMenu = Color(0xFFCBD5E1);

/// Fondo de las páginas (`ColoresPanel.neutro50`).
const _grisDeFondo = Color(0xFFF8FAFC);

Color? _colorDe(String hex) {
  final argb = argbDe(hex);
  return argb == null ? null : Color(argb);
}

double _contraste(Color a, Color b) => contraste(a.toARGB32(), b.toARGB32());

/// [color] cada vez más oscuro hasta que [contra] se lea encima.
Color _oscurecerHasta(
  Color color, {
  required Color contra,
  required double minimo,
}) {
  var hsl = HSLColor.fromColor(color);
  while (_contraste(hsl.toColor(), contra) < minimo && hsl.lightness > 0) {
    hsl = hsl.withLightness(math.max(hsl.lightness - 0.02, 0));
  }
  return hsl.toColor();
}

/// [color] si ya se lee sobre [fondo] (oscuro); si no, cada vez más claro
/// hasta que se lea.
Color _legibleSobre(Color color, Color fondo) {
  var hsl = HSLColor.fromColor(color);
  while (_contraste(hsl.toColor(), fondo) < contrasteMinimo &&
      hsl.lightness < 1) {
    hsl = hsl.withLightness(math.min(hsl.lightness + 0.03, 1));
  }
  return hsl.toColor();
}
