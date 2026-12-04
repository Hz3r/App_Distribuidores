import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/fechas.dart';
import '../../../shared/lectura_vigente.dart';
import '../../../shared/tema_app.dart';
import '../../inicio/presentation/inicio_providers.dart';
import '../../pagos/presentation/cuenta_providers.dart';
import '../../pagos/presentation/widgets/fila_pago.dart';
import '../domain/aviso_pago.dart';
import 'comprobantes_providers.dart';
import 'enviar_comprobante_screen.dart';

/// Aviso cuando el comprobante se envió.
const avisoComprobanteEnviado =
    'Comprobante enviado. Tu distribuidor lo revisará.';

/// Tarjeta "Pagos" del detalle de un pedido, con todo lo que tiene que ver
/// con pagarlo en un solo lugar:
///
/// 1. El botón "Ya pagué" (mientras falte pagar algo y no haya un
///    comprobante en revisión).
/// 2. "Pagos registrados": los pagos que el distribuidor ya anotó.
/// 3. "Comprobantes enviados": lo que la bodega avisó y sigue en revisión o
///    fue rechazado. Los aprobados no se listan: ya son un pago registrado.
///
/// Si no hay nada que mostrar, no ocupa lugar. Trae su propio espacio de
/// arriba. Un fallo al leer los pagos registrados no se muestra (esa parte
/// simplemente no aparece); uno al leer los comprobantes sí, con
/// "Reintentar", porque de ellos depende el botón.
class SeccionPagosPedido extends ConsumerWidget {
  const SeccionPagosPedido({required this.pedido, super.key});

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
    final suave = textos.bodyMedium?.copyWith(color: ColoresApp.textoSuave);
    final ahora = ref.watch(relojProvider)();

    // Solo los pagos de este pedido de esta bodega: al cambiar de membresía,
    // Riverpod conserva los anteriores mientras llegan los nuevos.
    final pagos =
        ref
            .watch(pagosDePedidoProvider(pedido.id))
            .valorVigente(
              (lista) => lista.every(
                (p) =>
                    p.distribuidorId == pedido.distribuidorId &&
                    p.clienteId == pedido.clienteId,
              ),
            ) ??
        const <Pago>[];

    final lectura = ref.watch(comprobantesDePedidoProvider(pedido.id));
    final comprobantes = lectura.value;
    final falloComprobantes = comprobantes == null && lectura.hasError;
    // Sin saber qué comprobantes hay, no se ofrece avisar otro pago.
    final puede = comprobantes != null && puedeAvisarPago(pedido, comprobantes);
    // Un comprobante aprobado ya es un pago registrado: se ve arriba, no dos
    // veces. Quedan los que esperan respuesta y los rechazados.
    final enviados = [
      for (final c in comprobantes ?? const <ComprobantePago>[])
        if (c.estado != EstadoComprobante.aprobado) c,
    ];

    final bloques = <List<Widget>>[
      if (puede)
        [
          Text(
            '¿Ya pagaste por Yape, Plin o transferencia? Envía la foto del '
            'comprobante y tu distribuidor confirmará el pago.',
            style: suave,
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
      if (pagos.isNotEmpty)
        [
          const _Subtitulo('Pagos registrados'),
          for (final (i, pago) in pagos.indexed) ...[
            if (i > 0) const Divider(height: 20, color: ColoresApp.borde),
            FilaPago(pago: pago, ahora: ahora, padding: EdgeInsets.zero),
          ],
        ],
      if (enviados.isNotEmpty)
        [
          const _Subtitulo('Comprobantes enviados'),
          for (final (i, comprobante) in enviados.indexed) ...[
            if (i > 0) const Divider(height: 24, color: ColoresApp.borde),
            _FilaComprobante(comprobante: comprobante, ahora: ahora),
          ],
        ],
      if (falloComprobantes)
        [
          Text('No pudimos cargar tus avisos de pago.', style: suave),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () =>
                  ref.invalidate(comprobantesDePedidoProvider(pedido.id)),
              child: const Text('Reintentar'),
            ),
          ),
        ],
    ];
    if (bloques.isEmpty) return const SizedBox.shrink();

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
              'Pagos',
              style: textos.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            for (final (i, bloque) in bloques.indexed) ...[
              if (i > 0) const Divider(height: 28, color: ColoresApp.borde),
              ...bloque,
            ],
          ],
        ),
      ),
    );
  }
}

/// Nombre de un grupo dentro de la tarjeta "Pagos".
class _Subtitulo extends StatelessWidget {
  const _Subtitulo(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        texto,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: ColoresApp.textoSuave,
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
      EstadoComprobante.pendiente => (context.marca.suave, context.marca.texto),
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
