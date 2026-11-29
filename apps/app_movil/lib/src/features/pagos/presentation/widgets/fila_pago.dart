import 'package:core/core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../shared/fechas.dart';
import '../../../../shared/tema_app.dart';
import '../../../../shared/widgets/texto_ajustable.dart';
import '../../domain/estado_cuenta.dart';

/// Un pago: pedido (si se da [numeroPedido]), fecha, método con su
/// referencia y monto. Sin [numeroPedido] (dentro del detalle de un pedido),
/// la fecha va primero y en negrita. Un pago anulado va tachado y lo dice; no
/// cuenta en ningún total.
class FilaPago extends StatelessWidget {
  const FilaPago({
    required this.pago,
    required this.ahora,
    this.numeroPedido,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    super.key,
  });

  final Pago pago;
  final DateTime ahora;

  /// El número del pedido al que se pagó; `null` lo oculta.
  final int? numeroPedido;

  /// Espacio alrededor de la fila.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final anulado = pago.anuladoEn != null;
    final referencia = pago.referencia?.trim() ?? '';
    final metodo = referencia.isEmpty
        ? textoMetodo(pago.metodo)
        : '${textoMetodo(pago.metodo)} · Ref. $referencia';
    final suave = textos.bodyMedium?.copyWith(color: ColoresApp.textoSuave);
    final fecha = fechaCorta(pago.creadoEn, ahora: ahora);
    final numero = numeroPedido;
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  numero == null ? fecha : 'Pedido #$numero',
                  style: textos.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (numero != null) Text(fecha, style: suave),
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
