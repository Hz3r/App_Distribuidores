import 'package:material_ui/material_ui.dart';

import 'tarjeta_indicador.dart';

/// Indicadores en rejilla: cuatro por fila en escritorio y dos (compactos)
/// en tablet y celular. Las tarjetas de una misma fila quedan del mismo
/// alto. [ancho] es el ancho disponible.
class RejillaIndicadores extends StatelessWidget {
  const RejillaIndicadores({
    required this.tarjetas,
    required this.ancho,
    super.key,
  });

  final List<TarjetaIndicador> tarjetas;
  final double ancho;

  @override
  Widget build(BuildContext context) {
    final columnas = ancho >= 960
        ? 4
        : ancho >= 300
        ? 2
        : 1;
    final compacta = ancho < 600;
    final hueco = compacta ? 10.0 : 16.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < tarjetas.length; i += columnas) ...[
          if (i > 0) SizedBox(height: hueco),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var j = i; j < i + columnas; j++) ...[
                  if (j > i) SizedBox(width: hueco),
                  Expanded(
                    child: j < tarjetas.length
                        ? tarjetas[j].conCompacta(compacta)
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
