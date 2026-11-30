import 'package:material_ui/material_ui.dart';

import '../../config/tema_panel.dart';

/// Subida (verde) o bajada (roja) frente a un periodo anterior. El sentido
/// también va en el texto para lectores de pantalla, no solo en el color.
class Variacion extends StatelessWidget {
  const Variacion({required this.sube, required this.texto, super.key});

  final bool sube;

  /// Lo que cambió y contra qué: "4% vs octubre".
  final String texto;

  @override
  Widget build(BuildContext context) {
    final color = sube ? ColoresPanel.exito500 : ColoresPanel.peligro500;
    return Semantics(
      label: '${sube ? 'Subió' : 'Bajó'} $texto',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            sube ? Icons.arrow_drop_up_rounded : Icons.arrow_drop_down_rounded,
            size: 18,
            color: color,
          ),
          Flexible(
            child: Text(
              texto,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
