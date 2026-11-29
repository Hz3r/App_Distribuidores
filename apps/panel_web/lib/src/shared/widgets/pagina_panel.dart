import 'package:material_ui/material_ui.dart';

/// Marco de una sección del panel: título, descripción, acciones a la derecha
/// y el contenido debajo. Va dentro de `PanelShell`.
class PaginaPanel extends StatelessWidget {
  /// Por debajo de este ancho, los botones van debajo del título.
  static const _anchoConAccionesAlLado = 720.0;

  const PaginaPanel({
    required this.titulo,
    required this.child,
    this.descripcion,
    this.acciones = const [],
    this.alVolver,
    super.key,
  });

  final String titulo;
  final String? descripcion;

  /// Botones de la cabecera (por ejemplo, "Nuevo producto").
  final List<Widget> acciones;

  /// Contenido; ocupa el alto que queda.
  final Widget child;

  /// Si viene, una flecha antes del título lleva a la página anterior (por
  /// ejemplo, de la ficha de un cliente a la lista).
  final VoidCallback? alVolver;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final descripcion = this.descripcion;
    final alVolver = this.alVolver;

    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 28, 32, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, limites) {
              final encabezado = Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (alVolver != null) ...[
                    IconButton(
                      tooltip: 'Volver',
                      onPressed: alVolver,
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(titulo, style: tema.textTheme.headlineMedium),
                        if (descripcion != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            descripcion,
                            style: tema.textTheme.bodyMedium?.copyWith(
                              color: tema.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              );
              if (acciones.isEmpty) return encabezado;
              // Si no hay espacio, los botones bajan debajo del título en
              // vez de cortarse.
              if (limites.maxWidth < _anchoConAccionesAlLado) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    encabezado,
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: acciones,
                    ),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: encabezado),
                  for (final accion in acciones) ...[
                    const SizedBox(width: 12),
                    accion,
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          Expanded(child: child),
        ],
      ),
    );
  }
}
