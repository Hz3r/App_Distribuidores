import 'package:material_ui/material_ui.dart';

import '../../config/tema_panel.dart';

final _letraONumero = RegExp(r'[\p{L}\p{N}]', unicode: true);

/// Hasta dos iniciales de [nombre], en mayúsculas: "Bodega Don Pepe" → "BD".
String inicialesDe(String nombre) {
  final iniciales = nombre
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty && _letraONumero.hasMatch(p[0]))
      .take(2)
      .map((p) => p[0].toUpperCase())
      .join();
  return iniciales.isEmpty ? '?' : iniciales;
}

/// Círculo con las iniciales de un negocio o persona. Es un adorno: el
/// nombre va siempre escrito al lado.
class AvatarIniciales extends StatelessWidget {
  const AvatarIniciales(this.nombre, {this.tamano = 36, super.key});

  final String nombre;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    final paleta = PaletaPanel.de(context);
    return ExcludeSemantics(
      child: Container(
        width: tamano,
        height: tamano,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: paleta.primario100,
          shape: BoxShape.circle,
        ),
        child: Text(
          inicialesDe(nombre),
          style: TextStyle(
            fontSize: tamano * 0.36,
            fontWeight: FontWeight.w700,
            color: paleta.primario700,
          ),
        ),
      ),
    );
  }
}
