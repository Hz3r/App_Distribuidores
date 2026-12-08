import 'package:material_ui/material_ui.dart';

import '../../../config/tema_panel.dart';

/// Vista previa pequeña del panel con los colores elegidos: el menú, la
/// opción elegida, la insignia de pedidos y un botón. Usa los mismos tonos
/// que calculará el panel ([PaletaPanel]).
class VistaPreviaPanel extends StatelessWidget {
  const VistaPreviaPanel({
    required this.nombre,
    required this.logo,
    required this.colorPrimario,
    required this.colorSecundario,
    super.key,
  });

  final String nombre;
  final Widget? logo;

  /// Colores en `#RRGGBB`; uno inválido se ve con el del diseño.
  final String colorPrimario;
  final String colorSecundario;

  @override
  Widget build(BuildContext context) {
    final paleta = PaletaPanel.desde(
      primario: colorPrimario,
      secundario: colorSecundario,
    );
    final logo = this.logo;

    Widget opcion(
      IconData icono,
      String texto, {
      bool elegida = false,
      int? insignia,
    }) {
      return Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        decoration: BoxDecoration(
          color: elegida ? paleta.primario700 : null,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          children: [
            Icon(
              icono,
              size: 12,
              color: elegida
                  ? paleta.acentoSobreOscuro
                  : ColoresPanel.neutro300,
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                texto,
                maxLines: 1,
                overflow: TextOverflow.clip,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: elegida ? FontWeight.w600 : FontWeight.w400,
                  color: elegida ? ColoresPanel.blanco : ColoresPanel.neutro300,
                ),
              ),
            ),
            if (insignia != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: paleta.acentoSobreOscuro,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$insignia',
                  style: TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.w700,
                    color: paleta.primario900,
                  ),
                ),
              ),
          ],
        ),
      );
    }

    final menu = Container(
      width: 104,
      color: paleta.primario900,
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: logo == null
                      ? paleta.acentoSobreOscuro
                      : ColoresPanel.blanco,
                  borderRadius: BorderRadius.circular(6),
                ),
                padding: const EdgeInsets.all(2),
                clipBehavior: Clip.antiAlias,
                child:
                    logo ??
                    Icon(
                      Icons.storefront_outlined,
                      size: 13,
                      color: paleta.primario900,
                    ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  nombre,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: ColoresPanel.blanco,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          opcion(Icons.bar_chart_rounded, 'Dashboard'),
          opcion(Icons.sell_outlined, 'Productos'),
          opcion(
            Icons.receipt_long_outlined,
            'Pedidos',
            elegida: true,
            insignia: 3,
          ),
          opcion(Icons.storefront_outlined, 'Clientes'),
        ],
      ),
    );

    final contenido = Expanded(
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: paleta.fondoDePagina),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Pedidos',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: ColoresPanel.neutro900,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: paleta.primario500,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'Nuevo pedido',
                      style: TextStyle(
                        fontSize: 8,
                        fontWeight: FontWeight.w600,
                        color: paleta.sobrePrimario,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  color: ColoresPanel.blanco,
                  border: Border.all(color: ColoresPanel.neutro200),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    for (final (numero, elegida) in [
                      ('#12', true),
                      ('#11', false),
                      ('#10', false),
                    ])
                      Container(
                        color: elegida ? paleta.primario50 : null,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        child: Row(
                          children: [
                            Text(
                              numero,
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: paleta.primarioTexto,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Container(
                                height: 5,
                                decoration: BoxDecoration(
                                  color: ColoresPanel.neutro200,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Semantics(
      label: 'Vista previa de tu panel',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ExcludeSemantics(
            child: Container(
              width: 280,
              height: 180,
              decoration: BoxDecoration(
                border: Border.all(color: ColoresPanel.neutro200),
                borderRadius: BorderRadius.circular(12),
              ),
              clipBehavior: Clip.antiAlias,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [menu, contenido],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Así se verá tu panel.',
            style: TextStyle(fontSize: 13, color: ColoresPanel.neutro500),
          ),
        ],
      ),
    );
  }
}
