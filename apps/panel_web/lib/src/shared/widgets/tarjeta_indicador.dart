import 'package:material_ui/material_ui.dart';

import '../../config/tema_panel.dart';
import 'etiqueta.dart';

/// Tarjeta con un número grande. Si se puede tocar, lleva a la sección
/// donde se atiende ese número.
class TarjetaIndicador extends StatelessWidget {
  const TarjetaIndicador({
    required this.etiqueta,
    required this.valor,
    required this.icono,
    required this.detalle,
    this.tono,
    this.alTocar,
    this.compacta = false,
    super.key,
  });

  final String etiqueta;
  final String valor;
  final IconData icono;
  final Widget detalle;

  /// Color del ícono cuando el número es un estado (aviso, peligro…). Sin
  /// él, los colores de la marca.
  final TonoEtiqueta? tono;
  final VoidCallback? alTocar;

  /// Con menos margen y letra, para ir de a dos por fila en celular.
  final bool compacta;

  /// La misma tarjeta, compacta o no.
  TarjetaIndicador conCompacta(bool compacta) => compacta == this.compacta
      ? this
      : TarjetaIndicador(
          etiqueta: etiqueta,
          valor: valor,
          icono: icono,
          detalle: detalle,
          tono: tono,
          alTocar: alTocar,
          compacta: compacta,
          key: key,
        );

  @override
  Widget build(BuildContext context) {
    final paleta = PaletaPanel.de(context);
    final fondoIcono = tono?.fondo ?? paleta.primario100;
    final colorIcono = tono?.texto ?? paleta.primario700;
    return Material(
      color: ColoresPanel.blanco,
      elevation: elevacionTarjeta,
      shadowColor: sombraTarjeta,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: ColoresPanel.neutro200),
      ),
      child: InkWell(
        onTap: alTocar,
        child: Padding(
          padding: EdgeInsets.all(compacta ? 14 : 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: fondoIcono,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: EdgeInsets.all(compacta ? 6 : 8),
                    child: Icon(
                      icono,
                      size: compacta ? 18 : 20,
                      color: colorIcono,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      etiqueta,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: ColoresPanel.neutro500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  valor,
                  style: TextStyle(
                    fontSize: compacta ? 20 : 24,
                    height: compacta ? 26 / 20 : 30 / 24,
                    fontWeight: FontWeight.w700,
                    color: ColoresPanel.neutro900,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              DefaultTextStyle.merge(
                style: const TextStyle(
                  fontSize: 12,
                  color: ColoresPanel.neutro500,
                ),
                child: detalle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
