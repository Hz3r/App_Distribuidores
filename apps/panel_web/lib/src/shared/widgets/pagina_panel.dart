import 'package:material_ui/material_ui.dart';

import '../../config/tema_panel.dart';

/// Margen de una página del panel según su ancho: más ajustado en celular.
double margenDePagina(double ancho) => ancho < 600 ? 16 : 32;

/// Cabecera de una sección: título, descripción y botones. Si no hay
/// espacio, los botones bajan debajo del título en vez de cortarse.
class EncabezadoPagina extends StatelessWidget {
  /// Por debajo de este ancho, los botones van debajo del título.
  static const _anchoConAccionesAlLado = 720.0;

  const EncabezadoPagina({
    required this.titulo,
    this.descripcion,
    this.acciones = const [],
    this.iconos = const [],
    this.alVolver,
    this.antesDelTitulo,
    this.juntoAlTitulo,
    super.key,
  });

  final String titulo;
  final String? descripcion;
  final List<Widget> acciones;

  /// Botones de icono (por ejemplo, actualizar). A diferencia de [acciones],
  /// nunca bajan: quedan siempre a la derecha del título.
  final List<Widget> iconos;
  final VoidCallback? alVolver;

  /// Va antes del título (por ejemplo, las iniciales de un cliente).
  final Widget? antesDelTitulo;

  /// Va a continuación del título (por ejemplo, su estado).
  final Widget? juntoAlTitulo;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final descripcion = this.descripcion;
    final alVolver = this.alVolver;
    final antes = antesDelTitulo;
    final junto = juntoAlTitulo;

    return LayoutBuilder(
      builder: (context, limites) {
        final angosto = limites.maxWidth < 600;
        final grande = tema.textTheme.headlineMedium;
        final estiloTitulo = angosto
            ? tema.textTheme.headlineSmall?.copyWith(
                fontWeight: grande?.fontWeight,
                color: grande?.color,
              )
            : grande;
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
            if (antes != null) ...[antes, const SizedBox(width: 12)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (junto == null)
                    Text(titulo, style: estiloTitulo)
                  else
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(titulo, style: estiloTitulo),
                        junto,
                      ],
                    ),
                  if (descripcion != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      descripcion,
                      // Sobre el azul del fondo, neutro500 no llega a 4.5:1.
                      style: tema.textTheme.bodyMedium?.copyWith(
                        color: ColoresPanel.neutro700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            ...iconos,
          ],
        );
        if (acciones.isEmpty) return encabezado;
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
    );
  }
}

/// Marco de una sección del panel: título, descripción, acciones a la derecha
/// y el contenido debajo. Va dentro de `PanelShell`.
class PaginaPanel extends StatelessWidget {
  const PaginaPanel({
    required this.titulo,
    required this.child,
    this.descripcion,
    this.acciones = const [],
    this.iconos = const [],
    this.alVolver,
    this.juntoAlTitulo,
    super.key,
  });

  final String titulo;
  final String? descripcion;

  /// Botones de la cabecera (por ejemplo, "Nuevo producto").
  final List<Widget> acciones;

  /// Botones de icono que quedan siempre junto al título.
  final List<Widget> iconos;
  final Widget? juntoAlTitulo;

  /// Contenido; ocupa el alto que queda.
  final Widget child;

  /// Si viene, una flecha antes del título lleva a la página anterior (por
  /// ejemplo, de la ficha de un cliente a la lista).
  final VoidCallback? alVolver;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 28, 32, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EncabezadoPagina(
            titulo: titulo,
            descripcion: descripcion,
            acciones: acciones,
            iconos: iconos,
            alVolver: alVolver,
            juntoAlTitulo: juntoAlTitulo,
          ),
          const SizedBox(height: 20),
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// Sección del panel que se desplaza **entera**, cabecera incluida: un solo
/// desplazamiento en cualquier pantalla, sin listas con barra propia.
///
/// [contenido] recibe el ancho útil (sin márgenes) y devuelve *slivers*;
/// con ese ancho decide, por ejemplo, entre tabla y tarjetas.
class PaginaDeslizable extends StatelessWidget {
  const PaginaDeslizable({
    required this.titulo,
    required this.contenido,
    this.descripcion,
    this.acciones = const [],
    this.iconos = const [],
    this.alVolver,
    this.antesDelTitulo,
    this.juntoAlTitulo,
    super.key,
  });

  final String titulo;
  final String? descripcion;
  final List<Widget> acciones;
  final List<Widget> iconos;
  final VoidCallback? alVolver;
  final Widget? antesDelTitulo;
  final Widget? juntoAlTitulo;
  final List<Widget> Function(BuildContext context, double ancho) contenido;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, limites) {
        final margen = margenDePagina(limites.maxWidth);
        final ancho = limites.maxWidth - margen * 2;
        final angosto = margen < 32;
        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                margen,
                angosto ? 20 : 28,
                margen,
                angosto ? 16 : 20,
              ),
              sliver: SliverToBoxAdapter(
                child: EncabezadoPagina(
                  titulo: titulo,
                  descripcion: descripcion,
                  acciones: acciones,
                  iconos: iconos,
                  alVolver: alVolver,
                  antesDelTitulo: antesDelTitulo,
                  juntoAlTitulo: juntoAlTitulo,
                ),
              ),
            ),
            for (final sliver in contenido(context, ancho))
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: margen),
                sliver: sliver,
              ),
            SliverToBoxAdapter(child: SizedBox(height: angosto ? 24 : 28)),
          ],
        );
      },
    );
  }
}
