import 'package:material_ui/material_ui.dart';

import '../../config/tema_panel.dart';

/// Una opción de [PastillasFiltro].
class PastillaFiltro {
  const PastillaFiltro({
    required this.texto,
    required this.seleccionada,
    required this.alTocar,
    this.icono,
    this.colorIcono = ColoresPanel.peligro500,
  });

  final String texto;
  final bool seleccionada;
  final VoidCallback alTocar;

  /// Icono antes del texto (por ejemplo, una alerta).
  final IconData? icono;

  /// Color del icono mientras la pastilla no está elegida.
  final Color colorIcono;
}

/// Filtros en forma de pastilla; la elegida va en azul oscuro. Con
/// [enUnaFila] (celular) no parten en varias filas: se deslizan de lado.
class PastillasFiltro extends StatelessWidget {
  const PastillasFiltro({
    required this.pastillas,
    this.enUnaFila = false,
    super.key,
  });

  final List<PastillaFiltro> pastillas;
  final bool enUnaFila;

  @override
  Widget build(BuildContext context) {
    final chips = [
      for (final p in pastillas) _Pastilla(p, centrarAlTocar: enUnaFila),
    ];
    if (!enUnaFila) return Wrap(spacing: 8, runSpacing: 8, children: chips);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (i, chip) in chips.indexed) ...[
            if (i > 0) const SizedBox(width: 8),
            chip,
          ],
        ],
      ),
    );
  }
}

class _Pastilla extends StatelessWidget {
  const _Pastilla(this.pastilla, {required this.centrarAlTocar});

  final PastillaFiltro pastilla;

  /// En la fila que se desliza: al tocarla se corre hasta el centro, así
  /// asoman las que siguen sin tener que arrastrar.
  final bool centrarAlTocar;

  void _alTocar(BuildContext context) {
    pastilla.alTocar();
    if (!centrarAlTocar) return;
    final caja = context.findRenderObject();
    if (caja == null) return;
    // Solo la fila de pastillas: la página no se mueve.
    Scrollable.maybeOf(context)?.position.ensureVisible(
      caja,
      alignment: 0.5,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final paleta = PaletaPanel.de(context);
    final elegida = pastilla.seleccionada;
    final icono = pastilla.icono;
    return ChoiceChip(
      label: Text(pastilla.texto),
      avatar: icono == null
          ? null
          : Icon(
              icono,
              size: 18,
              color: elegida ? ColoresPanel.blanco : pastilla.colorIcono,
            ),
      selected: elegida,
      onSelected: (_) => _alTocar(context),
      showCheckmark: false,
      selectedColor: paleta.primario900,
      backgroundColor: ColoresPanel.blanco,
      side: BorderSide(
        color: elegida ? paleta.primario900 : ColoresPanel.neutro200,
      ),
      shape: const StadiumBorder(),
      labelStyle: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: elegida ? ColoresPanel.blanco : ColoresPanel.neutro700,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
    );
  }
}
