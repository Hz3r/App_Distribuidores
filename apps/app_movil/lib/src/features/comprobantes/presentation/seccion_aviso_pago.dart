import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/fechas.dart';
import '../../../shared/tema_app.dart';
import '../../inicio/presentation/inicio_providers.dart';
import '../domain/aviso_pago.dart';
import 'comprobantes_providers.dart';
import 'enviar_comprobante_screen.dart';

/// Aviso cuando el comprobante se envió.
const avisoComprobanteEnviado =
    'Comprobante enviado. Tu distribuidor lo revisará.';

/// Tarjeta "Aviso de pago" del detalle de un pedido: el botón "Ya pagué"
/// (mientras falte pagar algo y no haya un comprobante en revisión) y los
/// comprobantes ya enviados con su respuesta. Si no hay nada que mostrar, no
/// ocupa lugar. Trae su propio espacio de arriba.
class SeccionAvisoPago extends ConsumerWidget {
  const SeccionAvisoPago({required this.pedido, super.key});

  final Pedido pedido;

  Future<void> _avisar(BuildContext context) async {
    final mensajero = ScaffoldMessenger.of(context);
    // Encima de la barra inferior, como una pantalla aparte.
    final enviado = await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => EnviarComprobanteScreen(pedido: pedido),
      ),
    );
    if (enviado != true) return;
    mensajero
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text(avisoComprobanteEnviado)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Theme.of(context).textTheme;
    final lectura = ref.watch(comprobantesDePedidoProvider(pedido.id));
    final comprobantes = lectura.value;

    final List<Widget> contenido;
    if (comprobantes == null) {
      // Mientras carga no se muestra nada: la tarjeta aparece con sus datos.
      if (!lectura.hasError) return const SizedBox.shrink();
      contenido = [
        Text(
          'No pudimos cargar tus avisos de pago.',
          style: textos.bodyMedium?.copyWith(color: ColoresApp.textoSuave),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () =>
                ref.invalidate(comprobantesDePedidoProvider(pedido.id)),
            child: const Text('Reintentar'),
          ),
        ),
      ];
    } else {
      final puede = puedeAvisarPago(pedido, comprobantes);
      if (!puede && comprobantes.isEmpty) return const SizedBox.shrink();
      final ahora = ref.watch(relojProvider)();
      contenido = [
        if (puede) ...[
          Text(
            '¿Ya pagaste por Yape, Plin o transferencia? Envía la foto del '
            'comprobante y tu distribuidor confirmará el pago.',
            style: textos.bodyMedium?.copyWith(color: ColoresApp.textoSuave),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => _avisar(context),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(altoBoton),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(radioApp),
              ),
              textStyle: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            icon: const Icon(Icons.receipt_long_outlined),
            label: const Text('Ya pagué'),
          ),
        ],
        for (final (i, comprobante) in comprobantes.indexed) ...[
          if (i > 0 || puede)
            const Divider(height: 24, color: ColoresApp.borde),
          _FilaComprobante(comprobante: comprobante, ahora: ahora),
        ],
      ];
    }

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: ColoresApp.borde),
          borderRadius: BorderRadius.circular(radioApp),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Aviso de pago',
              style: textos.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            ...contenido,
          ],
        ),
      ),
    );
  }
}

/// Un comprobante enviado: cuánto, cómo, cuándo y qué respondió el
/// distribuidor.
class _FilaComprobante extends StatelessWidget {
  const _FilaComprobante({required this.comprobante, required this.ahora});

  final ComprobantePago comprobante;
  final DateTime ahora;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final suave = textos.bodyMedium?.copyWith(color: ColoresApp.textoSuave);
    final operacion = comprobante.numeroOperacion;
    final motivo = comprobante.motivoRechazo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                '${comprobante.montoCentimos.formatoSoles} · '
                '${nombreMetodo(comprobante.metodo)}',
                style: textos.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 8),
            _EtiquetaComprobante(estado: comprobante.estado),
          ],
        ),
        Text(
          operacion == null
              ? 'Enviado: ${fechaCorta(comprobante.creadoEn, ahora: ahora)}'
              : 'Enviado: ${fechaCorta(comprobante.creadoEn, ahora: ahora)} · '
                    'operación $operacion',
          style: suave,
        ),
        switch (comprobante.estado) {
          EstadoComprobante.pendiente => Text(
            'Tu distribuidor lo está revisando.',
            style: suave,
          ),
          EstadoComprobante.rechazado => Text(
            motivo == null || motivo.isEmpty
                ? 'Tu distribuidor no lo aceptó.'
                : 'Motivo: $motivo',
            style: textos.bodyMedium?.copyWith(color: ColoresApp.error),
          ),
          EstadoComprobante.aprobado => const SizedBox.shrink(),
        },
      ],
    );
  }
}

/// Píldora con el estado del comprobante: azul en revisión, verde
/// confirmado, roja rechazado. El texto siempre dice el estado.
class _EtiquetaComprobante extends StatelessWidget {
  const _EtiquetaComprobante({required this.estado});

  final EstadoComprobante estado;

  @override
  Widget build(BuildContext context) {
    final (fondo, color) = switch (estado) {
      EstadoComprobante.pendiente => (ColoresApp.azulSuave, ColoresApp.azul),
      EstadoComprobante.aprobado => (ColoresApp.fondoExito, ColoresApp.exito),
      EstadoComprobante.rechazado => (ColoresApp.fondoError, ColoresApp.error),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        etiquetaEstadoComprobante(estado),
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}
