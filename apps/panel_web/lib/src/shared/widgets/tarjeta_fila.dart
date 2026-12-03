import 'package:material_ui/material_ui.dart';

import '../../config/tema_panel.dart';

/// Una fila de una lista, como tarjeta: lo que en pantallas anchas es una
/// fila de tabla, en celular es una de estas. Si se puede tocar, abre el
/// detalle de esa fila.
class TarjetaFila extends StatelessWidget {
  const TarjetaFila({
    required this.child,
    this.alTocar,
    this.relleno = const EdgeInsets.all(14),
    super.key,
  });

  final Widget child;
  final VoidCallback? alTocar;
  final EdgeInsetsGeometry relleno;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ColoresPanel.blanco,
      elevation: elevacionTarjeta,
      shadowColor: sombraTarjeta,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: ColoresPanel.neutro200),
      ),
      child: InkWell(
        onTap: alTocar,
        child: Padding(padding: relleno, child: child),
      ),
    );
  }
}

/// Nombre en negrita y, debajo, un dato secundario más pequeño.
class DosLineas extends StatelessWidget {
  const DosLineas(this.titulo, this.detalle, {super.key});

  final String titulo;
  final String? detalle;

  @override
  Widget build(BuildContext context) {
    final detalle = this.detalle;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          titulo,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: ColoresPanel.neutro900,
          ),
        ),
        if (detalle != null && detalle.isNotEmpty)
          Text(
            detalle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: ColoresPanel.neutro500),
          ),
      ],
    );
  }
}

/// Un dato con su rótulo encima, para las tarjetas de celular.
class DatoFila extends StatelessWidget {
  const DatoFila(this.rotulo, this.valor, {super.key});

  final String rotulo;
  final Widget valor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          rotulo,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11, color: ColoresPanel.neutro500),
        ),
        const SizedBox(height: 2),
        DefaultTextStyle.merge(
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: ColoresPanel.neutro900,
          ),
          child: valor,
        ),
      ],
    );
  }
}
