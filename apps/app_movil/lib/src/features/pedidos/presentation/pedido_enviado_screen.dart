import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/rutas.dart';
import '../../../shared/lectura_vigente.dart';
import '../../../shared/tema_app.dart';
import '../../inicio/presentation/inicio_providers.dart';
import '../../sesion/presentation/sesion_activa.dart';
import '../domain/linea_tiempo.dart';
import '../domain/textos_pedido.dart';
import 'pedidos_providers.dart';
import 'widgets/linea_tiempo_pedido.dart';

/// "¡Pedido enviado!": la confirmación tras crear el pedido [pedidoId], con
/// sus datos y su línea de tiempo. El pedido ya existe: si no se puede leer,
/// se muestra igual el éxito y los dos botones, nunca un error.
class PedidoEnviadoScreen extends ConsumerWidget {
  const PedidoEnviadoScreen({
    required this.pedidoId,
    this.eraPedidoAnterior = false,
    super.key,
  });

  final String pedidoId;

  /// El pedido es el de un intento anterior: los cambios que se hicieron al
  /// carrito después no se incluyeron, y se avisa.
  final bool eraPedidoAnterior;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membresia = ref.watch(membresiaActivaProvider);
    final distribuidor = membresia?.distribuidor?.nombreVisible ?? '';
    final lectura = ref.watch(pedidoPorIdProvider(pedidoId));
    // Solo un pedido de la bodega activa: al cambiar de membresía, el de la
    // anterior sigue en memoria mientras llega la lectura nueva.
    final pedido = lectura.valorVigente(
      (p) =>
          p != null &&
          p.distribuidorId == membresia?.distribuidorId &&
          p.clienteId == membresia?.clienteNegocioId,
    );
    final cargando = lectura.isLoading && pedido == null && !lectura.hasError;
    final textos = Theme.of(context).textTheme;

    final quien = distribuidor.isEmpty ? 'Tu distribuidor' : distribuidor;
    return PopScope(
      // Atrás no vuelve al carrito ni sale de la app: lleva al inicio.
      canPop: false,
      onPopInvokedWithResult: (salio, _) {
        if (!salio) context.go(AppRutas.inicio);
      },
      child: Scaffold(
        backgroundColor: ColoresApp.fondoPantalla,
        body: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 32, 16, 16),
            children: [
              const Center(
                child: CircleAvatar(
                  radius: 32,
                  backgroundColor: ColoresApp.fondoExito,
                  child: Icon(
                    Icons.check_rounded,
                    size: 36,
                    color: ColoresApp.exito,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                '¡Pedido enviado!',
                textAlign: TextAlign.center,
                style: textos.headlineMedium,
              ),
              const SizedBox(height: 8),
              Text(
                pedido == null
                    ? '$quien revisará y confirmará tu pedido.'
                    : '$quien revisará y confirmará tu pedido #${pedido.numero}.',
                textAlign: TextAlign.center,
                style: textos.bodyLarge?.copyWith(color: ColoresApp.textoSuave),
              ),
              if (eraPedidoAnterior) ...[
                const SizedBox(height: 12),
                Text(
                  'Tu pedido anterior sí se había enviado. Los cambios que '
                  'hiciste después no se incluyeron.',
                  textAlign: TextAlign.center,
                  style: textos.bodyMedium?.copyWith(color: ColoresApp.error),
                ),
              ],
              const SizedBox(height: 24),
              if (pedido != null)
                _Detalle(pedido: pedido, ahora: ref.watch(relojProvider)())
              else if (cargando)
                const Center(child: CircularProgressIndicator())
              else
                Text(
                  'Puedes ver el detalle en Mis pedidos.',
                  textAlign: TextAlign.center,
                  style: textos.bodyMedium?.copyWith(
                    color: ColoresApp.textoSuave,
                  ),
                ),
            ],
          ),
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: ColoresApp.borde)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton(
                    onPressed: () => context.go(AppRutas.pedidos),
                    child: const Text('Ver mis pedidos'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () => context.go(AppRutas.catalogo),
                    child: const Text('Seguir comprando'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// La tarjeta con los datos del pedido y la línea de tiempo.
class _Detalle extends StatelessWidget {
  const _Detalle({required this.pedido, required this.ahora});

  final Pedido pedido;
  final DateTime ahora;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final unidades = unidadesDe(pedido);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Tarjeta(
          child: Column(
            children: [
              _Fila(etiqueta: 'N.º de pedido', valor: '#${pedido.numero}'),
              _Fila(
                etiqueta: 'Productos',
                valor: '$unidades ${unidades == 1 ? 'producto' : 'productos'}',
              ),
              _Fila(etiqueta: 'Entrega', valor: textoEntrega(pedido)),
              _Fila(etiqueta: 'Pago', valor: textoPago(pedido)),
              const Divider(height: 20, color: ColoresApp.borde),
              _Fila(
                etiqueta: 'Total',
                valor: pedido.totalCentimos.formatoSoles,
                destacada: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _Tarjeta(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Estado del pedido',
                style: textos.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              LineaTiempoPedido(pasos: lineaDeTiempo(pedido), ahora: ahora),
            ],
          ),
        ),
      ],
    );
  }
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({required this.child});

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
      child: child,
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
