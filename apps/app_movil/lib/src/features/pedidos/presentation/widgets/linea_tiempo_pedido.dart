import 'package:material_ui/material_ui.dart';

import '../../../../shared/fechas.dart';
import '../../../../shared/tema_app.dart';
import '../../domain/linea_tiempo.dart';

/// La línea de tiempo de un pedido: un punto por paso, con su fecha si ya
/// ocurrió, "Pendiente" en el siguiente y "—" en los demás. [ahora] sirve
/// para escribir "Hoy" en las fechas.
class LineaTiempoPedido extends StatelessWidget {
  const LineaTiempoPedido({
    required this.pasos,
    required this.ahora,
    super.key,
  });

  final List<PasoPedido> pasos;
  final DateTime ahora;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < pasos.length; i++)
          _Paso(paso: pasos[i], ahora: ahora, esUltimo: i == pasos.length - 1),
      ],
    );
  }
}

class _Paso extends StatelessWidget {
  const _Paso({
    required this.paso,
    required this.ahora,
    required this.esUltimo,
  });

  final PasoPedido paso;
  final DateTime ahora;
  final bool esUltimo;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final suave = textos.bodyMedium?.copyWith(color: ColoresApp.textoSuave);
    final apagado = paso.estado == EstadoPaso.pendiente;
    final fecha = paso.fecha;
    final subtitulo = switch (paso.estado) {
      EstadoPaso.cumplido =>
        fecha == null ? null : fechaCorta(fecha, ahora: ahora),
      EstadoPaso.siguiente => 'Pendiente',
      EstadoPaso.pendiente => '—',
      EstadoPaso.cancelado =>
        fecha == null ? null : fechaCorta(fecha, ahora: ahora),
    };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                _Punto(estado: paso.estado),
                if (!esUltimo)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: paso.estado == EstadoPaso.cumplido
                          ? ColoresApp.exito
                          : ColoresApp.borde,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: esUltimo ? 0 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    paso.titulo,
                    style: textos.bodyLarge?.copyWith(
                      fontWeight: apagado ? FontWeight.w500 : FontWeight.w700,
                      color: switch (paso.estado) {
                        EstadoPaso.pendiente => ColoresApp.textoSuave,
                        EstadoPaso.cancelado => ColoresApp.error,
                        _ => ColoresApp.texto,
                      },
                    ),
                  ),
                  if (subtitulo != null) Text(subtitulo, style: suave),
                  if (paso.detalle case final detalle? when detalle.isNotEmpty)
                    Text(detalle, style: suave),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Punto extends StatelessWidget {
  const _Punto({required this.estado});

  final EstadoPaso estado;

  @override
  Widget build(BuildContext context) {
    return switch (estado) {
      EstadoPaso.cumplido => const Icon(
        Icons.check_circle,
        size: 24,
        color: ColoresApp.exito,
      ),
      EstadoPaso.siguiente => const Icon(
        Icons.radio_button_checked,
        size: 24,
        color: ColoresApp.azul,
      ),
      EstadoPaso.pendiente => const Icon(
        Icons.radio_button_unchecked,
        size: 24,
        color: ColoresApp.borde,
      ),
      EstadoPaso.cancelado => const Icon(
        Icons.cancel,
        size: 24,
        color: ColoresApp.error,
      ),
    };
  }
}
