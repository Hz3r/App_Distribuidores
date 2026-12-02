import 'package:material_ui/material_ui.dart';

import 'tarjeta_indicador.dart';

/// Indicadores en rejilla: [porFila] (cuatro) por fila en escritorio y dos
/// (compactos) en tablet y celular. Las tarjetas de una misma fila quedan
/// del mismo alto; si la última fila tiene menos, se reparten su ancho.
/// [ancho] es el ancho disponible.
class RejillaIndicadores extends StatelessWidget {
  const RejillaIndicadores({
    required this.tarjetas,
    required this.ancho,
    this.porFila = 4,
    super.key,
  });

  final List<TarjetaIndicador> tarjetas;
  final double ancho;
  final int porFila;

  @override
  Widget build(BuildContext context) {
    final columnas = ancho >= 960
        ? porFila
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
                for (
                  var j = i;
                  j < i + columnas && j < tarjetas.length;
                  j++
                ) ...[
                  if (j > i) SizedBox(width: hueco),
                  Expanded(child: tarjetas[j].conCompacta(compacta)),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
