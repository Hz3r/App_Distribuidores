import 'package:core/core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../shared/fechas.dart';
import '../../../../shared/tema_app.dart';
import '../../../../shared/widgets/texto_ajustable.dart';
import '../../../inicio/domain/resumen_compras.dart'
    show desfaseZonaDistribuidor;
import '../../domain/estado_cuenta.dart';

/// Un pedido con saldo en "Pedidos por pagar": número y día, saldo, total y
/// pagado, y cuándo se paga (en rojo si ya venció). Al tocarlo abre el
/// pedido.
class PedidoPorPagar extends StatelessWidget {
  const PedidoPorPagar({
    required this.pedido,
    required this.ahora,
    required this.alTocar,
    super.key,
  });

  final Pedido pedido;
  final DateTime ahora;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final vencido = estaVencido(pedido, ahora: ahora);
    final dia = fechaDia(
      pedido.creadoEn.toUtc().add(desfaseZonaDistribuidor),
      ahora: ahora,
    );
    final pagado = pedido.totalCentimos - pedido.saldoPendienteCentimos;
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radioApp),
        side: const BorderSide(color: ColoresApp.borde),
      ),
      child: InkWell(
        onTap: alTocar,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pedido #${pedido.numero} · $dia',
                      style: textos.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Total ${pedido.totalCentimos.formatoSoles} · '
                      'Pagado ${pagado.formatoSoles}',
                      style: textos.bodyMedium?.copyWith(
                        color: ColoresApp.textoSuave,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      textoVencimiento(pedido, ahora: ahora),
                      style: textos.bodyMedium?.copyWith(
                        color: vencido ? ColoresApp.error : ColoresApp.texto,
                        fontWeight: vencido ? FontWeight.w700 : null,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: TextoAjustable(
                  'Saldo ${pedido.saldoPendienteCentimos.formatoSoles}',
                  style: textos.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: vencido ? ColoresApp.error : ColoresApp.texto,
                  ),
                ),
              ),
              const Icon(Icons.chevron_right, color: ColoresApp.textoSuave),
            ],
          ),
        ),
      ),
    );
  }
}
