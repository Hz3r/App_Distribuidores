import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/tema_panel.dart';
import '../../../shared/formato.dart';
import '../../../shared/textos.dart';
import '../../../shared/widgets/avatar_iniciales.dart';
import '../../../shared/widgets/estados.dart';
import '../../../shared/widgets/etiqueta.dart';
import '../../../shared/widgets/tarjeta_fila.dart';
import '../../clientes/presentation/clientes_providers.dart';
import '../domain/comprobantes.dart';
import 'pedido_dialogos.dart';
import 'pedidos_providers.dart';

/// Texto y tono de la etiqueta de cada estado de un comprobante.
(String, TonoEtiqueta) etiquetaDeComprobante(EstadoComprobante estado) =>
    switch (estado) {
      EstadoComprobante.pendiente => ('Por revisar', TonoEtiqueta.info),
      EstadoComprobante.aprobado => ('Confirmado', TonoEtiqueta.exito),
      EstadoComprobante.rechazado => ('Rechazado', TonoEtiqueta.peligro),
    };

/// `1 comprobante de pago` / `3 comprobantes de pago`.
String cantidadDeComprobantes(int cantidad) =>
    cantidad == 1 ? '1 comprobante de pago' : '$cantidad comprobantes de pago';

/// Los comprobantes que la bodega envió por un pedido, con los botones para
/// confirmar o rechazar el que espera revisión. Sin comprobantes no ocupa
/// lugar.
class ComprobantesDePedido extends ConsumerWidget {
  const ComprobantesDePedido({required this.pedido, super.key});

  final Pedido pedido;

  Future<void> _aprobar(
    BuildContext context,
    ComprobantePago comprobante,
  ) async {
    final avisos = ScaffoldMessenger.maybeOf(context);
    final aprobado = await AprobarComprobanteDialogo.mostrar(
      context,
      comprobante: comprobante,
      pedido: pedido,
    );
    if (aprobado == true) {
      avisos?.showSnackBar(const SnackBar(content: Text('Pago confirmado.')));
    }
  }

  Future<void> _rechazar(
    BuildContext context,
    ComprobantePago comprobante,
  ) async {
    final avisos = ScaffoldMessenger.maybeOf(context);
    final rechazado = await mostrarRechazarComprobante(context, comprobante);
    if (rechazado == true) {
      avisos?.showSnackBar(
        const SnackBar(content: Text('Comprobante rechazado.')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final consulta = ref.watch(comprobantesDePedidoProvider(pedido.id));
    final comprobantes = consulta.value;
    if (comprobantes == null) {
      if (!consulta.hasError) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Row(
          children: [
            const Expanded(
              child: Text(
                'No pudimos leer los comprobantes de este pedido.',
                style: TextStyle(fontSize: 13, color: ColoresPanel.peligro500),
              ),
            ),
            TextButton(
              onPressed: () =>
                  ref.invalidate(comprobantesDePedidoProvider(pedido.id)),
              child: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }
    if (comprobantes.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 14),
        const Text(
          'Comprobantes que envió el cliente',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: ColoresPanel.neutro700,
          ),
        ),
        for (final comprobante in comprobantes)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: TarjetaComprobante(
              comprobante: comprobante,
              pedido: pedido,
              alAprobar: () => _aprobar(context, comprobante),
              alRechazar: () => _rechazar(context, comprobante),
            ),
          ),
      ],
    );
  }
}

/// Un comprobante: su foto en pequeño (se abre al tocarla), cuánto dijo
/// haber pagado la bodega, cómo, y en qué quedó.
class TarjetaComprobante extends StatelessWidget {
  const TarjetaComprobante({
    required this.comprobante,
    required this.pedido,
    required this.alAprobar,
    required this.alRechazar,
    super.key,
  });

  final ComprobantePago comprobante;
  final Pedido pedido;
  final VoidCallback alAprobar;
  final VoidCallback alRechazar;

  @override
  Widget build(BuildContext context) {
    final paleta = PaletaPanel.de(context);
    final (texto, tono) = etiquetaDeComprobante(comprobante.estado);
    final pendiente = comprobante.estado == EstadoComprobante.pendiente;
    final aprobable = sePuedeAprobar(comprobante, pedido);
    const menor = TextStyle(fontSize: 12, color: ColoresPanel.neutro500);

    return Container(
      decoration: BoxDecoration(
        color: pendiente ? paleta.primario100 : ColoresPanel.neutro50,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Miniatura(comprobante: comprobante),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Etiqueta(texto, tono: tono),
                    const SizedBox(height: 6),
                    Text(
                      '${comprobante.montoCentimos.formatoSoles} por '
                      '${metodoPagoLegible(comprobante.metodo)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: ColoresPanel.neutro900,
                      ),
                    ),
                    if (comprobante.numeroOperacion case final operacion?)
                      Text('N.º de operación: $operacion', style: menor),
                    Text(
                      'Enviado el ${fechaHoraCorta(comprobante.creadoEn)}',
                      style: menor,
                    ),
                    if (comprobante.motivoRechazo case final motivo?)
                      Text(
                        'Motivo: $motivo',
                        style: const TextStyle(
                          fontSize: 12,
                          color: ColoresPanel.neutro700,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (pendiente) ...[
            if (!aprobable) ...[
              const SizedBox(height: 10),
              Text(
                pedido.estado == EstadoPedido.cancelado
                    ? 'El pedido está cancelado: solo puedes rechazar este '
                          'comprobante.'
                    : 'El pedido ya está pagado: solo puedes rechazar este '
                          'comprobante.',
                style: const TextStyle(
                  fontSize: 12,
                  color: ColoresPanel.neutro700,
                ),
              ),
            ],
            const SizedBox(height: 10),
            // Si no caben lado a lado (panel angosto), van uno sobre otro.
            OverflowBar(
              alignment: MainAxisAlignment.end,
              spacing: 8,
              overflowSpacing: 8,
              overflowAlignment: OverflowBarAlignment.end,
              children: [
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: ColoresPanel.peligro500,
                    side: const BorderSide(color: ColoresPanel.peligro500),
                  ),
                  onPressed: alRechazar,
                  child: const Text('Rechazar comprobante'),
                ),
                if (aprobable)
                  FilledButton(
                    onPressed: alAprobar,
                    child: const Text('Confirmar pago'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// La foto del comprobante en pequeño. Al tocarla se abre grande.
class _Miniatura extends ConsumerWidget {
  const _Miniatura({required this.comprobante});

  static const _lado = 64.0;

  final ComprobantePago comprobante;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(urlComprobanteProvider(comprobante.imagenRuta));
    const rota = Icon(
      Icons.broken_image_outlined,
      color: ColoresPanel.neutro500,
    );
    return Tooltip(
      message: 'Ver la foto del comprobante',
      child: Material(
        color: ColoresPanel.blanco,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: ColoresPanel.neutro200),
        ),
        child: InkWell(
          onTap: () => mostrarFotoComprobante(context, comprobante),
          child: SizedBox.square(
            dimension: _lado,
            child: switch (url) {
              AsyncData(:final value) => Image.network(
                value,
                fit: BoxFit.cover,
                semanticLabel: 'Foto del comprobante',
                errorBuilder: (_, _, _) => rota,
              ),
              AsyncError() => rota,
              _ => const Center(
                child: SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            },
          ),
        ),
      ),
    );
  }
}

/// Abre la foto de un comprobante en grande. Se puede acercar con la rueda
/// o con dos dedos.
Future<void> mostrarFotoComprobante(
  BuildContext context,
  ComprobantePago comprobante,
) {
  return showDialog<void>(
    context: context,
    builder: (_) => _FotoComprobante(comprobante: comprobante),
  );
}

class _FotoComprobante extends ConsumerWidget {
  const _FotoComprobante({required this.comprobante});

  final ComprobantePago comprobante;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(urlComprobanteProvider(comprobante.imagenRuta));
    final operacion = comprobante.numeroOperacion;
    final noSeVe = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.broken_image_outlined, color: ColoresPanel.neutro500),
        const SizedBox(height: 8),
        const Text('No pudimos mostrar la foto.'),
        TextButton(
          onPressed: () =>
              ref.invalidate(urlComprobanteProvider(comprobante.imagenRuta)),
          child: const Text('Reintentar'),
        ),
      ],
    );
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 760),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 12),
              child: Row(
                children: [
                  Expanded(
                    child: DosLineas(
                      'Comprobante de '
                      '${comprobante.montoCentimos.formatoSoles}',
                      operacion == null
                          ? metodoPagoLegible(comprobante.metodo)
                          : '${metodoPagoLegible(comprobante.metodo)} · '
                                'operación $operacion',
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cerrar la foto',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ColoredBox(
                color: ColoresPanel.neutro50,
                child: switch (url) {
                  AsyncData(:final value) => InteractiveViewer(
                    maxScale: 5,
                    child: Image.network(
                      value,
                      fit: BoxFit.contain,
                      semanticLabel: 'Foto del comprobante',
                      loadingBuilder: (_, imagen, avance) => avance == null
                          ? imagen
                          : const SizedBox(height: 240, child: EstadoCarga()),
                      errorBuilder: (_, _, _) =>
                          SizedBox(height: 240, child: noSeVe),
                    ),
                  ),
                  AsyncError() => SizedBox(height: 240, child: noSeVe),
                  _ => const SizedBox(height: 240, child: EstadoCarga()),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Aviso de la pantalla Pedidos: cuántos comprobantes esperan revisión.
/// Sin comprobantes no ocupa lugar.
class AvisoComprobantes extends ConsumerWidget {
  const AvisoComprobantes({required this.alRevisar, super.key});

  /// Se llama con el comprobante elegido de la lista, para abrir su pedido.
  final void Function(ComprobantePorRevisar elegido) alRevisar;

  Future<void> _revisar(BuildContext context) async {
    final elegido = await showDialog<ComprobantePorRevisar>(
      context: context,
      builder: (_) => const _ComprobantesPorRevisarDialogo(),
    );
    if (elegido != null) alRevisar(elegido);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paleta = PaletaPanel.de(context);
    final pendientes =
        ref.watch(comprobantesPendientesProvider).value ??
        const <ComprobantePorRevisar>[];
    if (pendientes.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Semantics(
        liveRegion: true,
        child: Container(
          decoration: BoxDecoration(
            color: paleta.primario100,
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
          child: Row(
            children: [
              Icon(Icons.fact_check_outlined, color: paleta.primario700),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '${cantidadDeComprobantes(pendientes.length)} por revisar',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: paleta.primario900,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonal(
                onPressed: () => _revisar(context),
                child: const Text('Revisar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Lista de los comprobantes que esperan revisión. Al tocar uno se cierra
/// devolviéndolo, para abrir su pedido.
class _ComprobantesPorRevisarDialogo extends ConsumerWidget {
  const _ComprobantesPorRevisarDialogo();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final consulta = ref.watch(comprobantesPendientesProvider);
    final pendientes = consulta.value ?? const <ComprobantePorRevisar>[];
    final clientes =
        ref.watch(clientesProvider).value ?? const <ClienteNegocio>[];
    final nombres = {for (final c in clientes) c.id: c.nombreNegocio};

    return AlertDialog(
      title: const Text('Comprobantes por revisar'),
      contentPadding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      content: SizedBox(
        width: 440,
        child: pendientes.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(12),
                child: Text('Ya no queda ninguno por revisar.'),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(12, 0, 12, 8),
                    child: Text(
                      'Toca uno para abrir su pedido y confirmar o rechazar '
                      'el pago.',
                    ),
                  ),
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: pendientes.length,
                      itemBuilder: (context, indice) {
                        final porRevisar = pendientes[indice];
                        final comprobante = porRevisar.comprobante;
                        final cliente =
                            nombres[comprobante.clienteId] ?? 'Cliente';
                        return InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => Navigator.of(context).pop(porRevisar),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                AvatarIniciales(cliente),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: DosLineas(
                                    '$cliente · pedido '
                                        '#${porRevisar.numeroPedido}',
                                    '${comprobante.montoCentimos.formatoSoles} '
                                        'por '
                                        '${metodoPagoLegible(comprobante.metodo)}'
                                        ' · '
                                        '${fechaHoraCorta(comprobante.creadoEn)}',
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: ColoresPanel.neutro500,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cerrar'),
        ),
      ],
    );
  }
}
