import 'package:material_ui/material_ui.dart';

import '../../config/tema_panel.dart';

/// Bloque blanco con borde y título, para agrupar campos de una página de
/// ajustes (Configuración, Mi cuenta).
class TarjetaSeccion extends StatelessWidget {
  const TarjetaSeccion({
    required this.titulo,
    required this.child,
    this.descripcion,
    this.accion,
    this.margen = 24,
    super.key,
  });

  final String titulo;
  final String? descripcion;
  final Widget child;

  /// Va a la derecha del título (por ejemplo, un selector de año).
  final Widget? accion;

  /// Espacio interior; menor en celular.
  final double margen;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final descripcion = this.descripcion;
    final accion = this.accion;
    final encabezado = Semantics(
      header: true,
      child: Text(
        titulo,
        style: tema.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
          color: ColoresPanel.neutro900,
        ),
      ),
    );
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: ColoresPanel.blanco,
        border: Border.all(color: ColoresPanel.neutro200),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: EdgeInsets.all(margen),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (accion == null)
            encabezado
          else
            Row(
              children: [
                Expanded(child: encabezado),
                const SizedBox(width: 12),
                accion,
              ],
            ),
          if (descripcion != null) ...[
            const SizedBox(height: 4),
            Text(
              descripcion,
              style: tema.textTheme.bodyMedium?.copyWith(
                color: ColoresPanel.neutro500,
              ),
            ),
          ],
          SizedBox(height: margen < 24 ? 14 : 20),
          child,
        ],
      ),
    );
  }
}

/// Dato de solo lectura: etiqueta arriba y valor debajo.
class DatoFijo extends StatelessWidget {
  const DatoFijo({required this.etiqueta, required this.valor, super.key});

  final String etiqueta;

  /// Texto o widget (por ejemplo, una etiqueta de estado).
  final Object valor;

  @override
  Widget build(BuildContext context) {
    final valor = this.valor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          etiqueta,
          style: const TextStyle(fontSize: 12, color: ColoresPanel.neutro500),
        ),
        const SizedBox(height: 4),
        if (valor is Widget)
          valor
        else
          SelectableText(
            '$valor',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: ColoresPanel.neutro900,
            ),
          ),
      ],
    );
  }
}

/// Contenido desplazable de una página de ajustes, con ancho máximo.
class ContenidoAjustes extends StatelessWidget {
  const ContenidoAjustes({
    required this.children,
    this.anchoMaximo = 760,
    super.key,
  });

  final List<Widget> children;
  final double anchoMaximo;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(top: 20, bottom: 24),
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: anchoMaximo),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, hijo) in children.indexed) ...[
                if (i > 0) const SizedBox(height: 16),
                hijo,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
