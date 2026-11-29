import 'package:core/core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../shared/fechas.dart';
import '../../../../shared/tema_app.dart';
import '../../../../shared/widgets/texto_ajustable.dart';
import '../../domain/cuenta_repositorio.dart';
import '../../domain/estado_cuenta.dart';

/// Un pago en "Pagos recibidos": pedido, fecha, método con su referencia y
/// monto. Un pago anulado va tachado y lo dice; no cuenta en ningún total.
class FilaPago extends StatelessWidget {
  const FilaPago({required this.recibido, required this.ahora, super.key});

  final PagoRecibido recibido;
  final DateTime ahora;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final pago = recibido.pago;
    final anulado = pago.anuladoEn != null;
    final referencia = pago.referencia?.trim() ?? '';
    final metodo = referencia.isEmpty
        ? textoMetodo(pago.metodo)
        : '${textoMetodo(pago.metodo)} · Ref. $referencia';
    final suave = textos.bodyMedium?.copyWith(color: ColoresApp.textoSuave);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pedido #${recibido.numeroPedido}',
                  style: textos.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(fechaCorta(pago.creadoEn, ahora: ahora), style: suave),
                Text(metodo, style: suave),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                TextoAjustable(
                  pago.montoCentimos.formatoSoles,
                  style: textos.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: anulado ? ColoresApp.textoSuave : ColoresApp.texto,
                    decoration: anulado ? TextDecoration.lineThrough : null,
                  ),
                ),
                if (anulado)
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: ColoresApp.fondoError,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Anulado',
                      style: textos.bodySmall?.copyWith(
                        color: ColoresApp.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
