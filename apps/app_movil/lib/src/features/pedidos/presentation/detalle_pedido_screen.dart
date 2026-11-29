import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/rutas.dart';
import '../../../shared/fechas.dart';
import '../../../shared/lectura_vigente.dart';
import '../../../shared/tema_app.dart';
import '../../../shared/widgets/texto_ajustable.dart';
import '../../catalogo/presentation/widgets/mensaje_estado.dart';
import '../../inicio/presentation/inicio_providers.dart';
import '../../pagos/domain/estado_cuenta.dart' show textoMetodo;
import '../../pagos/presentation/cuenta_providers.dart';
import '../../sesion/presentation/sesion_activa.dart';
import '../domain/linea_tiempo.dart';
import '../domain/textos_pedido.dart';
import 'accion_repetir.dart';
import 'pedidos_providers.dart';
import 'widgets/etiqueta_estado.dart';
import 'widgets/linea_tiempo_pedido.dart';

/// Máximo de caracteres del motivo de una cancelación.
const maxMotivoCancelacion = 200;

/// Detalle del pedido [pedidoId] (`/pedidos/:id`): encabezado, línea de
/// tiempo, productos, entrega y pago, y las acciones "Repetir pedido" y, solo
/// mientras está recibido, "Cancelar pedido".
class DetallePedidoScreen extends ConsumerStatefulWidget {
  const DetallePedidoScreen({required this.pedidoId, super.key});

  final String pedidoId;

  @override
  ConsumerState<DetallePedidoScreen> createState() =>
      _DetallePedidoScreenState();
}

class _DetallePedidoScreenState extends ConsumerState<DetallePedidoScreen> {
  void _volver() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRutas.pedidos);
    }
  }

  /// Vuelve a leer el pedido para el deslizar hacia abajo. Si falla, se
  /// sigue mostrando lo que había.
  Future<void> _recargar() async {
    final mensajero = ScaffoldMessenger.of(context);
    ref
      ..invalidate(pedidoPorIdProvider(widget.pedidoId))
      ..invalidate(pagosDePedidoProvider(widget.pedidoId));
    try {
      await ref.read(pedidoPorIdProvider(widget.pedidoId).future);
    } catch (_) {
      mensajero.showSnackBar(
        const SnackBar(content: Text('No pudimos actualizar el pedido.')),
      );
    }
  }

  Future<void> _cancelar(Pedido pedido) async {
    final mensajero = ScaffoldMessenger.of(context);
    final motivo = await showDialog<String>(
      context: context,
      builder: (_) => _DialogoCancelar(numero: pedido.numero),
    );
    // La pantalla pudo cerrarse mientras el diálogo estaba abierto.
    if (motivo == null || !mounted) return;
    final aviso = await ref
        .read(cancelacionPedidoProvider.notifier)
        .cancelar(pedidoId: pedido.id, motivo: motivo);
    if (aviso == null) return;
    mensajero
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(aviso)));
  }

  @override
  Widget build(BuildContext context) {
    final membresia = ref.watch(membresiaActivaProvider);
    final lectura = ref.watch(pedidoPorIdProvider(widget.pedidoId));
    // Solo un pedido de la bodega activa: al cambiar de membresía, el de la
    // anterior sigue en memoria mientras llega la lectura nueva.
    final pedido = lectura.valorVigente(
      (p) =>
          p != null &&
          p.distribuidorId == membresia?.distribuidorId &&
          p.clienteId == membresia?.clienteNegocioId,
    );

    final Widget cuerpo;
    if (pedido != null) {
      cuerpo = RefreshIndicator(
        onRefresh: _recargar,
        child: _Detalle(
          pedido: pedido,
          ahora: ref.watch(relojProvider)(),
          cancelando: ref.watch(cancelacionPedidoProvider),
          alRepetir: () => repetirEnCarrito(context, ref, pedido),
          alCancelar: () => _cancelar(pedido),
        ),
      );
    } else if (lectura.mostrarError) {
      cuerpo = MensajeEstado(
        icono: Icons.cloud_off_outlined,
        mensaje: 'No pudimos cargar el pedido.',
        accion: 'Reintentar',
        alAccion: () => ref.invalidate(pedidoPorIdProvider(widget.pedidoId)),
      );
    } else if (lectura.isLoading) {
      cuerpo = const Center(child: CircularProgressIndicator());
    } else {
      cuerpo = MensajeEstado(
        icono: Icons.search_off_outlined,
        mensaje: 'No encontramos este pedido',
        accion: 'Ver mis pedidos',
        alAccion: () => context.go(AppRutas.pedidos),
      );
    }

    return Scaffold(
      backgroundColor: ColoresApp.fondoPantalla,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Encabezado(
              titulo: pedido == null ? 'Pedido' : 'Pedido #${pedido.numero}',
              estado: pedido?.estado,
              alVolver: _volver,
            ),
            Expanded(child: cuerpo),
          ],
        ),
      ),
    );
  }
}

class _Encabezado extends StatelessWidget {
  const _Encabezado({
    required this.titulo,
    required this.estado,
    required this.alVolver,
  });

  final String titulo;
  final EstadoPedido? estado;
  final VoidCallback alVolver;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 4),
      child: Row(
        children: [
          BackButton(onPressed: alVolver),
          Expanded(
            child: Text(
              titulo,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ),
          if (estado != null) ...[
            const SizedBox(width: 8),
            EtiquetaEstado(estado: estado!),
          ],
        ],
      ),
    );
  }
}

class _Detalle extends StatelessWidget {
  const _Detalle({
    required this.pedido,
    required this.ahora,
    required this.cancelando,
    required this.alRepetir,
    required this.alCancelar,
  });

  final Pedido pedido;
  final DateTime ahora;
  final bool cancelando;
  final VoidCallback alRepetir;
  final VoidCallback alCancelar;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final credito = pedido.condicionPago == CondicionPago.credito;
    final vence = pedido.venceEn;
    final nota = pedido.notaCliente?.trim() ?? '';
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 12),
          child: Text(
            fechaCorta(pedido.creadoEn, ahora: ahora),
            style: textos.bodyLarge?.copyWith(color: ColoresApp.textoSuave),
          ),
        ),
        _Tarjeta(
          titulo: 'Estado del pedido',
          child: LineaTiempoPedido(pasos: lineaDeTiempo(pedido), ahora: ahora),
        ),
        const SizedBox(height: 12),
        _Tarjeta(
          titulo: 'Productos',
          child: Column(
            children: [
              for (final (i, item) in pedido.items.indexed) ...[
                if (i > 0) const Divider(height: 20, color: ColoresApp.borde),
                _FilaProducto(item: item),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        _Tarjeta(
          titulo: 'Entrega y pago',
          child: Column(
            children: [
              _Fila(etiqueta: 'Entrega', valor: textoEntrega(pedido)),
              _Fila(etiqueta: 'Pago', valor: textoPago(pedido)),
              _Fila(
                etiqueta: 'Estado del pago',
                valor: etiquetaEstadoPago(pedido.estadoPago),
              ),
              if (credito) ...[
                _Fila(
                  etiqueta: 'Saldo pendiente',
                  valor: pedido.saldoPendienteCentimos.formatoSoles,
                ),
                if (vence != null)
                  _Fila(
                    etiqueta: 'Vence',
                    valor: fechaDia(vence, ahora: ahora),
                  ),
              ],
              if (nota.isNotEmpty) _Fila(etiqueta: 'Nota', valor: nota),
              const Divider(height: 20, color: ColoresApp.borde),
              _Fila(
                etiqueta: 'Total',
                valor: pedido.totalCentimos.formatoSoles,
                destacada: true,
              ),
            ],
          ),
        ),
        _SeccionPagos(pedido: pedido, ahora: ahora),
        const SizedBox(height: 20),
        FilledButton(onPressed: alRepetir, child: const Text('Repetir pedido')),
        if (pedido.estado == EstadoPedido.recibido) ...[
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: cancelando ? null : alCancelar,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(altoBoton),
              foregroundColor: ColoresApp.error,
              side: const BorderSide(color: ColoresApp.error),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(radioApp),
              ),
              textStyle: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            child: const Text('Cancelar pedido'),
          ),
        ],
      ],
    );
  }
}

/// Los pagos del pedido, del más antiguo al más reciente. No pinta nada sin
/// pagos, mientras carga, si la lectura falla (el resto del detalle sigue) ni
/// con pagos de otra bodega.
class _SeccionPagos extends ConsumerWidget {
  const _SeccionPagos({required this.pedido, required this.ahora});

  final Pedido pedido;
  final DateTime ahora;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pagos = ref
        .watch(pagosDePedidoProvider(pedido.id))
        .valorVigente(
          (lista) => lista.every(
            (p) =>
                p.distribuidorId == pedido.distribuidorId &&
                p.clienteId == pedido.clienteId,
          ),
        );
    if (pagos == null || pagos.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: _Tarjeta(
        titulo: 'Pagos',
        child: Column(
          children: [
            for (final (i, pago) in pagos.indexed) ...[
              if (i > 0) const Divider(height: 20, color: ColoresApp.borde),
              _FilaPago(pago: pago, ahora: ahora),
            ],
          ],
        ),
      ),
    );
  }
}

/// Un pago: fecha, método con su referencia y monto. Anulado va tachado y
/// lo dice.
class _FilaPago extends StatelessWidget {
  const _FilaPago({required this.pago, required this.ahora});

  final Pago pago;
  final DateTime ahora;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final suave = textos.bodyMedium?.copyWith(color: ColoresApp.textoSuave);
    final anulado = pago.anuladoEn != null;
    final referencia = pago.referencia?.trim() ?? '';
    final metodo = referencia.isEmpty
        ? textoMetodo(pago.metodo)
        : '${textoMetodo(pago.metodo)} · Ref. $referencia';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                fechaCorta(pago.creadoEn, ahora: ahora),
                style: textos.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              Text(metodo, style: suave),
            ],
          ),
        ),
        const SizedBox(width: 12),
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
    );
  }
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({required this.titulo, required this.child});

  final String titulo;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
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
            titulo,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// Una línea del pedido, con los nombres y el precio guardados al comprar.
class _FilaProducto extends StatelessWidget {
  const _FilaProducto({required this.item});

  final PedidoItem item;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final suave = textos.bodyMedium?.copyWith(color: ColoresApp.textoSuave);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.nombreProducto,
                style: textos.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              Text(item.nombrePresentacion, style: suave),
              Text(
                '${item.cantidad} × '
                '${item.precioUnitarioCentimos.formatoSoles}',
                style: suave,
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(
          item.subtotalCentimos.formatoSoles,
          style: textos.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila({
    required this.etiqueta,
    required this.valor,
    this.destacada = false,
  });

  final String etiqueta;
  final String valor;
  final bool destacada;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final estilo = destacada
        ? textos.titleMedium?.copyWith(fontWeight: FontWeight.w800)
        : textos.bodyLarge;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            etiqueta,
            style: estilo?.copyWith(
              color: destacada ? null : ColoresApp.textoSuave,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(valor, textAlign: TextAlign.end, style: estilo),
          ),
        ],
      ),
    );
  }
}

/// Pide el motivo de la cancelación (obligatorio) y lo devuelve ya sin
/// espacios sobrantes; `null` si se vuelve sin cancelar.
class _DialogoCancelar extends StatefulWidget {
  const _DialogoCancelar({required this.numero});

  final int numero;

  @override
  State<_DialogoCancelar> createState() => _DialogoCancelarState();
}

class _DialogoCancelarState extends State<_DialogoCancelar> {
  final _motivo = TextEditingController();

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('¿Cancelar el pedido #${widget.numero}?'),
      content: TextField(
        controller: _motivo,
        autofocus: true,
        maxLength: maxMotivoCancelacion,
        maxLines: 3,
        minLines: 1,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: 'Motivo',
          hintText: 'Cuéntale a tu distribuidor por qué cancelas',
        ),
        onChanged: (_) => setState(() {}),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Volver'),
        ),
        TextButton(
          onPressed: _motivo.text.trim().isEmpty
              ? null
              : () => Navigator.of(context).pop(_motivo.text.trim()),
          style: TextButton.styleFrom(foregroundColor: ColoresApp.error),
          child: const Text('Confirmar cancelación'),
        ),
      ],
    );
  }
}
