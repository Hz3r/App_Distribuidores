import 'package:material_ui/material_ui.dart';

import '../../config/tema_panel.dart';

/// Una barra de [GraficoBarras].
class BarraGrafico {
  const BarraGrafico({
    required this.rotulo,
    required this.valor,
    required this.valorLegible,
    required this.descripcion,
    this.destacada = false,
  });

  /// Texto bajo la barra ("Ene", "lun").
  final String rotulo;
  final int valor;

  /// El valor como se lee ("S/ 120.00"); se rotula en la barra más alta.
  final String valorLegible;

  /// Lo que dice al pasar el cursor y a un lector de pantalla.
  final String descripcion;

  /// Resalta el rótulo (por ejemplo, el mes en curso).
  final bool destacada;
}

/// Barras de una sola serie y un solo color: el título de la tarjeta ya
/// dice qué se mide, así que no lleva leyenda. Solo se rotula la barra más
/// alta; el resto se lee al pasar el cursor (y un lector de pantalla recibe
/// el valor de cada una).
class GraficoBarras extends StatelessWidget {
  const GraficoBarras({required this.barras, this.alto = 132, super.key});

  final List<BarraGrafico> barras;

  /// Alto de la barra más alta.
  final double alto;

  @override
  Widget build(BuildContext context) {
    final maximo = barras.fold(0, (m, b) => b.valor > m ? b.valor : m);
    final indiceMaximo = barras.indexWhere((b) => b.valor == maximo);

    return Column(
      children: [
        SizedBox(
          // Deja sitio arriba para el rótulo de la barra más alta.
          height: alto + 20,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final (i, barra) in barras.indexed)
                Expanded(
                  child: _Barra(
                    barra: barra,
                    alto: maximo <= 0 ? 0 : alto * barra.valor / maximo,
                    rotulada: maximo > 0 && i == indiceMaximo,
                  ),
                ),
            ],
          ),
        ),
        // Línea base: fina y discreta.
        const Divider(),
        const SizedBox(height: 6),
        Row(
          children: [
            for (final barra in barras)
              Expanded(
                child: Text(
                  barra.rotulo,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.clip,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: barra.destacada
                        ? FontWeight.w700
                        : FontWeight.w400,
                    color: barra.destacada
                        ? ColoresPanel.neutro900
                        : ColoresPanel.neutro500,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Barra extends StatelessWidget {
  const _Barra({
    required this.barra,
    required this.alto,
    required this.rotulada,
  });

  final BarraGrafico barra;
  final double alto;
  final bool rotulada;

  @override
  Widget build(BuildContext context) {
    final paleta = PaletaPanel.de(context);
    return Semantics(
      label: barra.descripcion,
      child: Tooltip(
        message: barra.descripcion,
        // Toda la columna responde al cursor, no solo la barra.
        child: ColoredBox(
          color: Colors.transparent,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (rotulada)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    barra.valorLegible,
                    maxLines: 1,
                    overflow: TextOverflow.visible,
                    softWrap: false,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: ColoresPanel.neutro700,
                    ),
                  ),
                ),
              // Hasta 28 px de ancho; en celular, más fina para que quepan.
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 46),
                child: FractionallySizedBox(
                  widthFactor: 0.6,
                  child: Container(
                    height: alto,
                    decoration: BoxDecoration(
                      gradient: paleta.degradadoBarraVertical,
                      // Redondeada arriba, recta en la línea base.
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(4),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
