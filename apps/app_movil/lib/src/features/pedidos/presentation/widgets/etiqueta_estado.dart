import 'package:core/core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../shared/tema_app.dart';
import '../../domain/textos_pedido.dart';

/// Píldora con un punto y el estado del pedido: roja si está cancelado, verde
/// en los demás.
class EtiquetaEstado extends StatelessWidget {
  const EtiquetaEstado({required this.estado, super.key});

  final EstadoPedido estado;

  @override
  Widget build(BuildContext context) {
    final cancelado = estado == EstadoPedido.cancelado;
    final color = cancelado ? ColoresApp.error : ColoresApp.exito;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: cancelado ? ColoresApp.fondoError : ColoresApp.fondoExito,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: const SizedBox.square(dimension: 7),
          ),
          const SizedBox(width: 6),
          // Puede pasar a dos líneas ("Listo para recoger" a lo angosto).
          Flexible(
            child: Text(
              etiquetaEstadoPedido(estado),
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: color, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
