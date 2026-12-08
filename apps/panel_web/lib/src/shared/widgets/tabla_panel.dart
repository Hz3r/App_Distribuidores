import 'package:material_ui/material_ui.dart';

import '../../config/tema_panel.dart';

/// Columna de una [TablaPanel]. Con [ancho] es fija; si no, reparte el
/// espacio que queda según [flex].
class ColumnaTabla {
  const ColumnaTabla(
    this.titulo, {
    this.flex = 1,
    this.ancho,
    this.aLaDerecha = false,
  });

  final String titulo;
  final int flex;
  final double? ancho;
  final bool aLaDerecha;
}

/// Tabla del panel: encabezado fijo y filas con desplazamiento, dentro de
/// una tarjeta. Las celdas de cada fila van en el mismo orden que [columnas].
class TablaPanel extends StatelessWidget {
  const TablaPanel({
    required this.columnas,
    required this.cantidadFilas,
    required this.celdasDeFila,
    this.alTocarFila,
    this.filaSeleccionada,
    super.key,
  });

  final List<ColumnaTabla> columnas;
  final int cantidadFilas;
  final List<Widget> Function(BuildContext context, int indice) celdasDeFila;

  /// Si viene, cada fila se puede tocar (por ejemplo, para ver su detalle).
  final void Function(int indice)? alTocarFila;

  /// Índice de la fila resaltada, o null.
  final int? filaSeleccionada;

  @override
  Widget build(BuildContext context) {
    final alTocar = alTocarFila;
    return Material(
      color: ColoresPanel.blanco,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: ColoresPanel.neutro200),
      ),
      child: Column(
        children: [
          _EncabezadoTabla(columnas),
          const Divider(),
          Expanded(
            child: ListView.separated(
              itemCount: cantidadFilas,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (context, indice) => _FilaTabla(
                columnas: columnas,
                celdas: celdasDeFila(context, indice),
                alTocar: alTocar == null ? null : () => alTocar(indice),
                seleccionada: indice == filaSeleccionada,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// La misma tabla como *sliver*, para una página que se desplaza entera
/// (ver `PaginaDeslizable`): la tarjeta crece con sus filas y no tiene
/// barra propia.
class SliverTablaPanel extends StatelessWidget {
  const SliverTablaPanel({
    required this.columnas,
    required this.cantidadFilas,
    required this.celdasDeFila,
    this.alTocarFila,
    this.filaSeleccionada,
    super.key,
  });

  final List<ColumnaTabla> columnas;
  final int cantidadFilas;
  final List<Widget> Function(BuildContext context, int indice) celdasDeFila;
  final void Function(int indice)? alTocarFila;

  /// Índice de la fila resaltada, o null.
  final int? filaSeleccionada;

  static const _radio = Radius.circular(16);

  @override
  Widget build(BuildContext context) {
    final alTocar = alTocarFila;
    return DecoratedSliver(
      decoration: BoxDecoration(
        color: ColoresPanel.blanco,
        borderRadius: const BorderRadius.all(_radio),
        border: Border.all(color: ColoresPanel.neutro200),
        boxShadow: sombraDeCaja,
      ),
      sliver: SliverPadding(
        // Deja ver el borde de la tarjeta.
        padding: const EdgeInsets.all(1),
        sliver: SliverMainAxisGroup(
          slivers: [
            SliverToBoxAdapter(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: _radio),
                child: _EncabezadoTabla(columnas),
              ),
            ),
            SliverList.builder(
              itemCount: cantidadFilas,
              itemBuilder: (context, indice) {
                final ultima = indice == cantidadFilas - 1;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Divider(),
                    _FilaTabla(
                      columnas: columnas,
                      celdas: celdasDeFila(context, indice),
                      alTocar: alTocar == null ? null : () => alTocar(indice),
                      seleccionada: indice == filaSeleccionada,
                      borde: ultima
                          ? const BorderRadius.vertical(bottom: _radio)
                          : null,
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _EncabezadoTabla extends StatelessWidget {
  const _EncabezadoTabla(this.columnas);

  final List<ColumnaTabla> columnas;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: ColoresPanel.neutro50,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: _fila(columnas, [
        for (final columna in columnas)
          Text(
            columna.titulo.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.7,
              color: ColoresPanel.neutro500,
            ),
          ),
      ]),
    );
  }
}

class _FilaTabla extends StatelessWidget {
  const _FilaTabla({
    required this.columnas,
    required this.celdas,
    this.alTocar,
    this.seleccionada = false,
    this.borde,
  });

  final List<ColumnaTabla> columnas;
  final List<Widget> celdas;
  final VoidCallback? alTocar;
  final bool seleccionada;

  /// Esquinas de la fila (la última de una tarjeta redondeada).
  final BorderRadius? borde;

  @override
  Widget build(BuildContext context) {
    final paleta = PaletaPanel.de(context);
    final fila = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: _fila(columnas, celdas),
    );
    final alTocar = this.alTocar;
    if (alTocar == null) return fila;
    return Semantics(
      selected: seleccionada,
      child: Material(
        color: seleccionada ? paleta.primario50 : Colors.transparent,
        borderRadius: borde,
        clipBehavior: borde == null ? Clip.none : Clip.antiAlias,
        child: InkWell(onTap: alTocar, child: fila),
      ),
    );
  }
}

Widget _fila(List<ColumnaTabla> columnas, List<Widget> celdas) {
  assert(celdas.length == columnas.length, 'Una celda por columna.');
  return Row(
    children: [
      for (final (i, celda) in celdas.indexed) ...[
        if (i > 0) const SizedBox(width: 16),
        _celda(columnas[i], celda),
      ],
    ],
  );
}

Widget _celda(ColumnaTabla columna, Widget contenido) {
  final alineada = Align(
    alignment: columna.aLaDerecha
        ? Alignment.centerRight
        : Alignment.centerLeft,
    child: contenido,
  );
  final ancho = columna.ancho;
  return ancho != null
      ? SizedBox(width: ancho, child: alineada)
      : Expanded(flex: columna.flex, child: alineada);
}
