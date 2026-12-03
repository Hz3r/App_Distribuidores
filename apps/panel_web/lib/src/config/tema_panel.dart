import 'package:material_ui/material_ui.dart';

import 'paleta_panel.dart';

export 'paleta_panel.dart';

/// Colores fijos del panel (mismas variables que Figma): grises y estados.
/// No cambian con la marca del distribuidor. Los de la marca (principal y
/// secundario, con sus tonos) están en `PaletaPanel`.
abstract final class ColoresPanel {
  static const Color neutro900 = Color(0xFF0F172A);
  static const Color neutro700 = Color(0xFF334155);
  static const Color neutro500 = Color(0xFF64748B);
  static const Color neutro300 = Color(0xFFCBD5E1);
  static const Color neutro200 = Color(0xFFE2E8F0);
  static const Color neutro100 = Color(0xFFF1F5F9);
  static const Color neutro50 = Color(0xFFF8FAFC);
  static const Color blanco = Color(0xFFFFFFFF);

  static const Color exito500 = Color(0xFF16A34A);
  static const Color exito100 = Color(0xFFDCFCE7);
  static const Color aviso500 = Color(0xFFD97706);
  static const Color aviso100 = Color(0xFFFEF3C7);
  static const Color peligro500 = Color(0xFFDC2626);
  static const Color peligro100 = Color(0xFFFEE2E2);

  /// Etiquetas informativas ("Por revisar", "Confirmado"). Azules siempre,
  /// para no confundirse con un aviso si la marca es naranja o roja.
  static const Color info700 = Color(0xFF123E84);
  static const Color info100 = Color(0xFFE6EFFD);

  /// Disponibilidad normal de un producto.
  static const Color disponible500 = Color(0xFF14B8A6);
}

/// Sombra de las tarjetas, para que se despeguen del fondo de la página.
const double elevacionTarjeta = 3;
const Color sombraTarjeta = Color(0x380F172A);

/// La misma sombra para cajas que no son `Material` (la tabla).
const List<BoxShadow> sombraDeCaja = [
  BoxShadow(color: Color(0x1F0F172A), blurRadius: 12, offset: Offset(0, 3)),
];

/// Tema del panel web con los colores de la marca del distribuidor. Sin
/// [paleta], los del diseño.
ThemeData temaPanel([PaletaPanel paleta = PaletaPanel.porDefecto]) {
  final esquema =
      ColorScheme.fromSeed(
        seedColor: paleta.primario500,
        brightness: Brightness.light,
      ).copyWith(
        primary: paleta.primario500,
        onPrimary: paleta.sobrePrimario,
        secondary: paleta.acento500,
        onSecondary: ColoresPanel.blanco,
        surface: ColoresPanel.blanco,
        // Sin el tinte lila de Material 3 en diálogos, menús y chips.
        surfaceContainerLowest: ColoresPanel.blanco,
        surfaceContainerLow: ColoresPanel.blanco,
        surfaceContainer: ColoresPanel.blanco,
        surfaceContainerHigh: ColoresPanel.blanco,
        surfaceContainerHighest: ColoresPanel.neutro100,
        surfaceTint: Colors.transparent,
        secondaryContainer: paleta.primario100,
        onSecondaryContainer: paleta.primario700,
        onSurface: ColoresPanel.neutro900,
        onSurfaceVariant: ColoresPanel.neutro500,
        outline: ColoresPanel.neutro300,
        outlineVariant: ColoresPanel.neutro200,
        error: ColoresPanel.peligro500,
      );

  final base = ThemeData(useMaterial3: true, colorScheme: esquema);
  final borde = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: ColoresPanel.neutro300),
  );

  return base.copyWith(
    extensions: [paleta],
    scaffoldBackgroundColor: ColoresPanel.neutro50,
    textTheme: base.textTheme.copyWith(
      headlineMedium: base.textTheme.headlineMedium?.copyWith(
        fontSize: 28,
        height: 34 / 28,
        fontWeight: FontWeight.w700,
        color: ColoresPanel.neutro900,
      ),
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
        color: ColoresPanel.neutro900,
      ),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(
        color: ColoresPanel.neutro700,
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: ColoresPanel.blanco,
      foregroundColor: ColoresPanel.neutro900,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
    ),
    inputDecorationTheme: base.inputDecorationTheme.copyWith(
      filled: true,
      fillColor: ColoresPanel.blanco,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: borde,
      enabledBorder: borde,
      focusedBorder: borde.copyWith(
        borderSide: BorderSide(color: paleta.primarioTexto, width: 2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    // Los botones sin relleno van sobre blanco: llevan el tono que se lee.
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: paleta.primarioTexto),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: paleta.primarioTexto,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        side: BorderSide(color: paleta.primarioTexto, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    // Aviso corto: tarjeta blanca, flotante y angosta (a todo lo ancho
    // tapaba el menú lateral). Se desvanece sola.
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      width: 420,
      backgroundColor: ColoresPanel.blanco,
      elevation: 8,
      contentTextStyle: base.textTheme.bodyMedium?.copyWith(
        fontWeight: FontWeight.w500,
        color: ColoresPanel.neutro900,
      ),
      closeIconColor: ColoresPanel.neutro500,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: ColoresPanel.neutro200),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: ColoresPanel.neutro200,
      thickness: 1,
      space: 1,
    ),
  );
}
