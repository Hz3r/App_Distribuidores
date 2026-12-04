import 'package:core/core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../shared/tema_app.dart';
import '../../../../shared/widgets/texto_ajustable.dart';
import '../../domain/estado_cuenta.dart';

/// La tarjeta de arriba de "Pagos y deuda": lo que se debe, lo vencido (en
/// rojo) y lo que se paga al recibir; sin deuda ni pedidos por pagar, "Estás
/// al día". Con [creditoHabilitado], una fila con el límite, lo usado y lo
/// disponible.
class ResumenCuenta extends StatelessWidget {
  const ResumenCuenta({
    required this.estado,
    required this.creditoHabilitado,
    super.key,
  });

  final EstadoCuenta estado;
  final bool creditoHabilitado;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final limite = estado.limiteCreditoCentimos;
    final disponible = estado.creditoDisponibleCentimos;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radioApp),
        border: Border.all(color: ColoresApp.borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (estado.alDia)
            Row(
              children: [
                const Icon(Icons.check_circle_outline, color: ColoresApp.exito),
                const SizedBox(width: 8),
                Text(
                  'Estás al día',
                  style: textos.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: ColoresApp.exito,
                  ),
                ),
              ],
            )
          else ...[
            _FilaResumen(
              clave: 'deuda',
              etiqueta: 'Debes',
              centimos: estado.deudaCentimos,
              grande: true,
            ),
            if (estado.vencidoCentimos > 0)
              _FilaResumen(
                clave: 'vencido',
                etiqueta: 'Vencido',
                centimos: estado.vencidoCentimos,
                color: ColoresApp.error,
              ),
            if (estado.porPagarAlRecibirCentimos > 0)
              _FilaResumen(
                clave: 'por-pagar-al-recibir',
                etiqueta: 'Por pagar al recibir',
                centimos: estado.porPagarAlRecibirCentimos,
              ),
          ],
          if (creditoHabilitado) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: ColoresApp.borde),
            const SizedBox(height: 12),
            Column(
              key: const ValueKey('resumen-credito'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Crédito',
                  style: textos.bodyMedium?.copyWith(
                    color: ColoresApp.textoSuave,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (limite != null)
                      _CifraCredito(etiqueta: 'Límite', centimos: limite),
                    _CifraCredito(
                      etiqueta: 'Usado',
                      centimos: estado.creditoUsadoCentimos,
                    ),
                    if (disponible != null)
                      _CifraCredito(
                        etiqueta: 'Disponible',
                        centimos: disponible,
                      ),
                  ],
                ),
                if (estado.creditoBloqueado)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Crédito bloqueado por deuda vencida',
                      style: textos.bodyMedium?.copyWith(
                        color: ColoresApp.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// "Debes ........ S/ 320.00": etiqueta a la izquierda y monto a la derecha.
class _FilaResumen extends StatelessWidget {
  const _FilaResumen({
    required this.clave,
    required this.etiqueta,
    required this.centimos,
    this.color,
    this.grande = false,
  });

  final String clave;
  final String etiqueta;
  final int centimos;
  final Color? color;
  final bool grande;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    return Padding(
      key: ValueKey('resumen-$clave'),
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              etiqueta,
              style: (grande ? textos.bodyLarge : textos.bodyMedium)?.copyWith(
                color: color ?? ColoresApp.texto,
                fontWeight: grande ? FontWeight.w700 : null,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: TextoAjustable(
              centimos.formatoSoles,
              style: textos.bodyLarge?.copyWith(
                fontSize: grande ? 24 : 16,
                fontWeight: FontWeight.w800,
                color: color ?? ColoresApp.texto,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CifraCredito extends StatelessWidget {
  const _CifraCredito({required this.etiqueta, required this.centimos});

  final String etiqueta;
  final int centimos;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            etiqueta,
            style: textos.bodyMedium?.copyWith(color: ColoresApp.textoSuave),
          ),
          TextoAjustable(
            centimos.formatoSoles,
            style: textos.bodyLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
