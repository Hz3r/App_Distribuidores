import 'package:core/core.dart' show ConfigTema;
import 'package:material_ui/material_ui.dart';

/// Colores fijos de la app móvil, tomados de las maquetas. [azul],
/// [azulSuave] y [turquesa] son la marca por defecto: dentro de un
/// distribuidor se usan los suyos, con `context.marca` (ver [ColoresMarca]).
/// Algunos tonos se
/// oscurecieron para que el texto blanco encima tenga contraste suficiente.
abstract final class ColoresApp {
  /// Fondo de la bienvenida.
  static const marino = Color(0xFF0B2A5B);

  /// Tarjeta sobre el fondo [marino].
  static const marinoClaro = Color(0xFF143D7A);

  /// Acento y botón "Tengo un código". Lleva texto blanco encima.
  static const turquesa = Color(0xFF0F766E);

  /// Iconos de acento sobre [marino].
  static const turquesaClaro = Color(0xFF2DD4BF);

  /// Botón principal.
  static const azul = Color(0xFF2563EB);

  /// Fondos suaves: casillas del código, botón secundario, iconos.
  static const azulSuave = Color(0xFFE8F0FE);

  /// Texto secundario sobre [marino].
  static const textoSobreMarino = Color(0xFFBFD3F2);

  static const texto = Color(0xFF0F172A);
  static const textoSuave = Color(0xFF64748B);
  static const borde = Color(0xFFE2E8F0);

  /// Fondo de los campos de solo lectura.
  static const fondoSoloLectura = Color(0xFFF1F5F9);
  static const exito = Color(0xFF0F766E);
  static const fondoExito = Color(0xFFD7F5EE);
  static const error = Color(0xFFB91C1C);
  static const fondoError = Color(0xFFFDE8E8);

  /// Fondo gris muy claro de las pantallas con tarjetas blancas (inicio).
  static const fondoPantalla = Color(0xFFF8FAFC);
}

/// Radio de esquinas de botones, tarjetas y casillas.
const radioApp = 12.0;

/// Alto de los botones de ancho completo.
const altoBoton = 52.0;

/// Los colores de la marca del distribuidor (`distribuidores.config_tema`),
/// ya listos para pintar: además de sus dos colores, los que se derivan de
/// ellos para que todo se lea bien sea cual sea el color que el distribuidor
/// elija en su panel.
///
/// Se lee con `context.marca`. Sin distribuidor (bienvenida, registro,
/// ingreso) son los de la app ([porDefecto]).
@immutable
class ColoresMarca extends ThemeExtension<ColoresMarca> {
  const ColoresMarca({
    required this.primario,
    required this.sobrePrimario,
    required this.suave,
    required this.texto,
    required this.secundario,
    required this.sobreSecundario,
  });

  /// La marca de [config]. Con `null`, o si un color no tiene la forma
  /// `#RRGGBB`, usa el de la app: un tema mal guardado no rompe nada.
  ///
  /// Si el panel tiene una marca propia y la app otra (`config_tema.app`),
  /// toma la de la app (`marcaDeLaApp`).
  factory ColoresMarca.de(ConfigTema? config) {
    if (config == null) return porDefecto;
    final marca = config.marcaDeLaApp;
    final primario = colorDeHex(marca.colorPrimario) ?? ColoresApp.azul;
    final secundario = colorDeHex(marca.colorSecundario) ?? ColoresApp.turquesa;
    final suave = Color.alphaBlend(
      primario.withValues(alpha: 0.12),
      Colors.white,
    );
    return ColoresMarca(
      primario: primario,
      sobrePrimario: colorSobre(primario),
      suave: suave,
      texto: legibleSobre(primario, fondo: suave),
      secundario: secundario,
      sobreSecundario: colorSobre(secundario),
    );
  }

  /// La marca de la app, sin distribuidor.
  static const porDefecto = ColoresMarca(
    primario: ColoresApp.azul,
    sobrePrimario: Colors.white,
    suave: ColoresApp.azulSuave,
    texto: ColoresApp.azul,
    secundario: ColoresApp.turquesa,
    sobreSecundario: Colors.white,
  );

  /// `color_primario`: botones, opciones elegidas y bordes activos.
  final Color primario;

  /// Texto e iconos encima de [primario]: blanco u oscuro, el que se lea.
  final Color sobrePrimario;

  /// [primario] muy aclarado, para fondos (avatar, tramo elegido, avisos).
  final Color suave;

  /// [primario] para texto e iconos sobre blanco o sobre [suave]. Si el
  /// color del distribuidor es claro (un amarillo), se oscurece hasta que se
  /// lea.
  final Color texto;

  /// `color_secundario`: insignias (lo que hay en el carrito).
  final Color secundario;

  /// Texto encima de [secundario].
  final Color sobreSecundario;

  @override
  ColoresMarca copyWith({
    Color? primario,
    Color? sobrePrimario,
    Color? suave,
    Color? texto,
    Color? secundario,
    Color? sobreSecundario,
  }) => ColoresMarca(
    primario: primario ?? this.primario,
    sobrePrimario: sobrePrimario ?? this.sobrePrimario,
    suave: suave ?? this.suave,
    texto: texto ?? this.texto,
    secundario: secundario ?? this.secundario,
    sobreSecundario: sobreSecundario ?? this.sobreSecundario,
  );

  @override
  ColoresMarca lerp(ColoresMarca? otro, double t) {
    if (otro == null) return this;
    return ColoresMarca(
      primario: Color.lerp(primario, otro.primario, t)!,
      sobrePrimario: Color.lerp(sobrePrimario, otro.sobrePrimario, t)!,
      suave: Color.lerp(suave, otro.suave, t)!,
      texto: Color.lerp(texto, otro.texto, t)!,
      secundario: Color.lerp(secundario, otro.secundario, t)!,
      sobreSecundario: Color.lerp(sobreSecundario, otro.sobreSecundario, t)!,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ColoresMarca &&
      other.primario == primario &&
      other.sobrePrimario == sobrePrimario &&
      other.suave == suave &&
      other.texto == texto &&
      other.secundario == secundario &&
      other.sobreSecundario == sobreSecundario;

  @override
  int get hashCode => Object.hash(
    primario,
    sobrePrimario,
    suave,
    texto,
    secundario,
    sobreSecundario,
  );
}

/// Acceso corto a la marca del distribuidor desde un widget.
extension MarcaDelTema on BuildContext {
  /// Los colores de la marca del tema actual.
  ColoresMarca get marca =>
      Theme.of(this).extension<ColoresMarca>() ?? ColoresMarca.porDefecto;
}

/// El color `#RRGGBB` de [hex] (con o sin `#`, en mayúsculas o minúsculas);
/// `null` si no tiene esa forma.
Color? colorDeHex(String hex) {
  final limpio = hex.trim().replaceFirst('#', '');
  if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(limpio)) return null;
  return Color(int.parse('FF$limpio', radix: 16));
}

/// Contraste entre [a] y [b] según WCAG: de 1 (iguales) a 21 (negro sobre
/// blanco).
double contraste(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final (claro, oscuro) = la >= lb ? (la, lb) : (lb, la);
  return (claro + 0.05) / (oscuro + 0.05);
}

/// El color para escribir encima de [fondo]: blanco o el texto oscuro de la
/// app, el que tenga más contraste.
Color colorSobre(Color fondo) =>
    contraste(Colors.white, fondo) >= contraste(ColoresApp.texto, fondo)
    ? Colors.white
    : ColoresApp.texto;

/// Contraste mínimo de un texto normal (WCAG AA).
const _contrasteMinimo = 4.5;

/// [color] tal cual si se lee sobre [fondo]; si no, cada vez más oscuro
/// (mismo tono) hasta que se lea.
Color legibleSobre(Color color, {Color fondo = Colors.white}) {
  if (contraste(color, fondo) >= _contrasteMinimo) return color;
  final hsl = HSLColor.fromColor(color);
  for (var luz = hsl.lightness - 0.02; luz > 0; luz -= 0.02) {
    final oscuro = hsl.withLightness(luz).toColor();
    if (contraste(oscuro, fondo) >= _contrasteMinimo) return oscuro;
  }
  return ColoresApp.texto;
}

/// Tema de la app móvil con la marca de [config] (el `config_tema` del
/// distribuidor con el que se está dentro). Sin [config], el de la app.
ThemeData temaApp([ConfigTema? config]) {
  final marca = ColoresMarca.de(config);
  final esquema = ColorScheme.fromSeed(
    seedColor: marca.primario,
    primary: marca.primario,
    onPrimary: marca.sobrePrimario,
    primaryContainer: marca.suave,
    onPrimaryContainer: marca.texto,
    secondary: marca.secundario,
    onSecondary: marca.sobreSecundario,
    error: ColoresApp.error,
    surface: Colors.white,
    onSurface: ColoresApp.texto,
  );
  final forma = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(radioApp),
  );
  const textoBoton = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);

  return ThemeData(
    useMaterial3: true,
    colorScheme: esquema,
    extensions: [marca],
    // Los botones de texto y de borde van sobre blanco: con el color que se
    // lee, no con el de la marca tal cual.
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: marca.texto),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(foregroundColor: marca.texto),
    ),
    scaffoldBackgroundColor: Colors.white,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: ColoresApp.texto,
      centerTitle: false,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(altoBoton),
        shape: forma,
        textStyle: textoBoton,
        disabledBackgroundColor: ColoresApp.borde,
        disabledForegroundColor: ColoresApp.textoSuave,
      ),
    ),
    textTheme: const TextTheme(
      headlineMedium: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w800,
        height: 1.2,
        color: ColoresApp.texto,
      ),
      bodyLarge: TextStyle(fontSize: 16, height: 1.4, color: ColoresApp.texto),
      bodyMedium: TextStyle(fontSize: 14, height: 1.4, color: ColoresApp.texto),
    ),
  );
}
