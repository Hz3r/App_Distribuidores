import 'package:material_ui/material_ui.dart';

import '../../config/tema_panel.dart';

/// Barra horizontal que muestra una parte de un total (de 0 a 1), con el
/// color pleno a la izquierda y más claro hacia la derecha.
class BarraDegradada extends StatelessWidget {
  const BarraDegradada({
    required this.valor,
    required this.etiqueta,
    this.color,
    this.alto = 8,
    super.key,
  });

  final double valor;

  /// Qué mide, para lectores de pantalla.
  final String etiqueta;

  /// Si no se da, el color principal de la marca.
  final Color? color;
  final double alto;

  @override
  Widget build(BuildContext context) {
    final parte = valor.isNaN ? 0.0 : valor.clamp(0.0, 1.0);
    final color = this.color ?? PaletaPanel.de(context).primario500;
    return Semantics(
      label: etiqueta,
      value: '${(parte * 100).round()}%',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: Container(
          height: alto,
          color: ColoresPanel.neutro100,
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: parte,
            heightFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: LinearGradient(
                  colors: [color, Color.lerp(color, ColoresPanel.blanco, 0.6)!],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
