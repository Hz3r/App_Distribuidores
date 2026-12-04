import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/rutas.dart';
import '../../../shared/lectura_vigente.dart';
import '../../../shared/tema_app.dart';
import '../../catalogo/presentation/widgets/mensaje_estado.dart';
import '../../inicio/presentation/inicio_providers.dart';
import '../../sesion/presentation/sesion_activa.dart';
import 'cuenta_providers.dart';
import 'widgets/fila_pago.dart';
import 'widgets/pedido_por_pagar.dart';
import 'widgets/resumen_cuenta.dart';

/// "Pagos y deuda": cuánto debe la bodega y cuánto está vencido, su crédito,
/// los pedidos por pagar y los pagos que registró el distribuidor. Solo
/// lectura. Se relee al deslizar hacia abajo y al abrirla con
/// [abrirPagosYDeuda].
class PagosScreen extends ConsumerWidget {
  const PagosScreen({super.key});

  /// Vuelve a pedir la deuda y los pagos. Si fallan, se sigue mostrando lo
  /// que había y [build] lo avisa.
  Future<void> _recargar(WidgetRef ref) async {
    invalidarCuenta(ref.invalidate);
    try {
      await Future.wait([
        ref.read(estadoCuentaProvider.future),
        ref.read(listaPagosProvider.future),
      ]);
    } catch (_) {
      // El aviso lo da el oyente de [build].
    }
  }

  void _avisarSiFallo(
    BuildContext context,
    AsyncValue<Object?> lectura,
    bool hayDatos,
    String mensaje,
  ) {
    // Un refresco que falla con datos ya cargados los conserva y lo avisa.
    if (!hayDatos || lectura.isLoading) return;
    if (!lectura.hasError || !lectura.hasValue) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mensaje)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (:lectura, :cuenta) = observarEstadoCuenta(ref);
    final (lectura: lecturaPagos, :pagina) = observarPagos(ref);
    final creditoHabilitado = ref.watch(
      membresiaActivaProvider.select(
        (m) => m?.clienteNegocio?.creditoHabilitado ?? false,
      ),
    );

    ref
      ..listen(
        estadoCuentaProvider,
        (_, nueva) => _avisarSiFallo(
          context,
          nueva,
          cuenta != null,
          'No pudimos actualizar tu estado de cuenta.',
        ),
      )
      ..listen(
        listaPagosProvider,
        (_, nueva) => _avisarSiFallo(
          context,
          nueva,
          pagina != null,
          'No pudimos actualizar tus pagos.',
        ),
      );

    final Widget cuerpo;
    if (cuenta == null) {
      cuerpo = !lectura.mostrarError
          ? const Center(child: CircularProgressIndicator())
          : MensajeEstado(
              icono: Icons.cloud_off_outlined,
              mensaje: 'No pudimos cargar tu estado de cuenta.',
              accion: 'Reintentar',
              alAccion: () => invalidarCuenta(ref.invalidate),
            );
    } else {
      final ahora = ref.watch(relojProvider)();
      final estado = cuenta.estadoA(ahora);
      cuerpo = RefreshIndicator(
        onRefresh: () => _recargar(ref),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            ResumenCuenta(estado: estado, creditoHabilitado: creditoHabilitado),
            if (estado.porPagar.isNotEmpty) ...[
              const _Seccion('Pedidos por pagar'),
              for (final pedido in estado.porPagar) ...[
                PedidoPorPagar(
                  pedido: pedido,
                  ahora: ahora,
                  alTocar: () =>
                      context.push(AppRutas.detallePedido(pedido.id)),
                ),
                const SizedBox(height: 8),
              ],
            ],
            const _Seccion('Pagos recibidos'),
            if (pagina == null)
              !lecturaPagos.mostrarError
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  : _ErrorPagos(
                      alReintentar: () => ref.invalidate(listaPagosProvider),
                    )
            else if (pagina.pagos.isEmpty)
              const _SinPagos()
            else ...[
              _TarjetaPagos(
                children: [
                  for (final recibido in pagina.pagos)
                    FilaPago(
                      pago: recibido.pago,
                      numeroPedido: recibido.numeroPedido,
                      ahora: ahora,
                    ),
                ],
              ),
              if (pagina.hayMas)
                _CargarMas(
                  // Si un refresco falló, la página vieja puede traer el
                  // giro encendido.
                  cargando: pagina.cargandoMas && !lecturaPagos.hasError,
                  alCargar: () async {
                    final ok = await ref
                        .read(listaPagosProvider.notifier)
                        .cargarMas();
                    if (!ok && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('No pudimos cargar más pagos.'),
                        ),
                      );
                    }
                  },
                ),
            ],
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: ColoresApp.fondoPantalla,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _Encabezado(),
            Expanded(child: cuerpo),
          ],
        ),
      ),
    );
  }
}

class _Encabezado extends StatelessWidget {
  const _Encabezado();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 16, 4),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Volver',
            onPressed: () {
              final router = GoRouter.of(context);
              if (router.canPop()) {
                router.pop();
              } else {
                router.go(AppRutas.perfil);
              }
            },
            icon: const Icon(Icons.arrow_back),
          ),
          Expanded(
            child: Text(
              'Pagos y deuda',
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(fontSize: 22),
            ),
          ),
        ],
      ),
    );
  }
}

class _Seccion extends StatelessWidget {
  const _Seccion(this.titulo);

  final String titulo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 20, 0, 8),
      child: Text(
        titulo,
        style: Theme.of(context).textTheme.bodyLarge
            ?.copyWith(fontWeight: FontWeight.w800),
      ),
    );
  }
}

/// Los pagos dentro de una sola tarjeta, separados por una línea.
class _TarjetaPagos extends StatelessWidget {
  const _TarjetaPagos({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radioApp),
        side: const BorderSide(color: ColoresApp.borde),
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: ColoresApp.borde),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _SinPagos extends StatelessWidget {
  const _SinPagos();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Text(
        'Aún no tienes pagos registrados',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(color: ColoresApp.textoSuave),
      ),
    );
  }
}

class _ErrorPagos extends StatelessWidget {
  const _ErrorPagos({required this.alReintentar});

  final VoidCallback alReintentar;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 8),
        Text(
          'No pudimos cargar tus pagos.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: alReintentar,
          child: const Text('Reintentar'),
        ),
      ],
    );
  }
}

class _CargarMas extends StatelessWidget {
  const _CargarMas({required this.cargando, required this.alCargar});

  final bool cargando;
  final VoidCallback alCargar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: cargando
          ? const Center(child: CircularProgressIndicator())
          : OutlinedButton(
              onPressed: alCargar,
              child: const Text('Cargar más'),
            ),
    );
  }
}
