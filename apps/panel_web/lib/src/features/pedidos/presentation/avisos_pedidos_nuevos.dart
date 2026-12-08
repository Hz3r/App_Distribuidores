import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/rutas.dart';
import '../../../config/tema_panel.dart';
import '../../../shared/textos.dart';
import '../../clientes/presentation/clientes_providers.dart';
import '../domain/pedidos_en_vivo.dart';
import 'pedidos_providers.dart';

/// Avisos de los pedidos que van llegando: tarjetas en la esquina de arriba
/// que se desvanecen solas. Va encima de la sección, en cualquier pantalla
/// del panel.
///
/// No usa el aviso corto de Material (`SnackBar`): con un botón dentro, ese
/// aviso no se cierra solo y se quedaba fijo en todas las pantallas.
class AvisosPedidosNuevos extends ConsumerStatefulWidget {
  const AvisosPedidosNuevos({super.key});

  /// Cuánto se ve cada aviso antes de desvanecerse.
  static const duracion = Duration(seconds: 6);

  /// Cuántos avisos se ven a la vez; si llegan más, sale el más antiguo.
  static const maximo = 3;

  @override
  ConsumerState<AvisosPedidosNuevos> createState() =>
      _AvisosPedidosNuevosState();
}

class _AvisosPedidosNuevosState extends ConsumerState<AvisosPedidosNuevos> {
  /// Del más reciente al más antiguo.
  final _visibles = <PedidoNuevo>[];

  void _quitar(PedidoNuevo pedido) {
    if (mounted) setState(() => _visibles.remove(pedido));
  }

  void _ver(PedidoNuevo pedido) {
    ref.read(pedidoPorAbrirProvider.notifier).abrir(pedido.id);
    GoRouter.maybeOf(context)?.go(AppRutas.pedidos);
    _quitar(pedido);
  }

  @override
  Widget build(BuildContext context) {
    // Cada pedido nuevo que llega de otra persona se avisa una vez.
    ref.listen(pedidosEnVivoProvider.select((e) => e.ultimoNuevo), (
      antes,
      nuevo,
    ) {
      if (nuevo == null || nuevo == antes) return;
      setState(() {
        _visibles
          ..remove(nuevo)
          ..insert(0, nuevo);
        if (_visibles.length > AvisosPedidosNuevos.maximo) {
          _visibles.removeLast();
        }
      });
    });
    // Al cambiar de distribuidor, los avisos del anterior ya no valen.
    ref.listen(
      pedidosEnVivoProvider.select(
        (e) => e.conexion == ConexionPedidos.inactiva,
      ),
      (_, inactiva) {
        if (inactiva && _visibles.isNotEmpty) setState(_visibles.clear);
      },
    );
    final clientes =
        ref.watch(clientesProvider).value ?? const <ClienteNegocio>[];

    return Align(
      alignment: Alignment.topRight,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final pedido in _visibles)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _TarjetaAviso(
                    key: ValueKey(pedido.id),
                    pedido: pedido,
                    cliente: clientes
                        .where((c) => c.id == pedido.clienteId)
                        .firstOrNull
                        ?.nombreNegocio,
                    alVer: () => _ver(pedido),
                    alCerrar: () => _quitar(pedido),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Un pedido recién llegado: entra deslizándose, espera y se desvanece.
class _TarjetaAviso extends StatefulWidget {
  const _TarjetaAviso({
    required this.pedido,
    required this.cliente,
    required this.alVer,
    required this.alCerrar,
    super.key,
  });

  final PedidoNuevo pedido;

  /// Nombre del negocio, si ya se conoce.
  final String? cliente;
  final VoidCallback alVer;

  /// Se llama cuando el aviso terminó de salir.
  final VoidCallback alCerrar;

  @override
  State<_TarjetaAviso> createState() => _TarjetaAvisoState();
}

class _TarjetaAvisoState extends State<_TarjetaAviso>
    with SingleTickerProviderStateMixin {
  late final _animacion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );
  late final _curva = CurvedAnimation(
    parent: _animacion,
    curve: Curves.easeOutCubic,
  );
  late final _posicion = Tween<Offset>(
    begin: const Offset(0, -0.2),
    end: Offset.zero,
  ).animate(_curva);

  Timer? _temporizador;
  bool _saliendo = false;

  @override
  void initState() {
    super.initState();
    _animacion.forward();
    _programar();
  }

  @override
  void dispose() {
    _temporizador?.cancel();
    _curva.dispose();
    _animacion.dispose();
    super.dispose();
  }

  void _programar() {
    _temporizador?.cancel();
    _temporizador = Timer(AvisosPedidosNuevos.duracion, _salir);
  }

  /// Desvanece el aviso y, al terminar, lo quita.
  Future<void> _salir() async {
    if (_saliendo) return;
    _saliendo = true;
    _temporizador?.cancel();
    await _animacion.reverse();
    if (mounted) widget.alCerrar();
  }

  @override
  Widget build(BuildContext context) {
    final paleta = PaletaPanel.de(context);
    final pedido = widget.pedido;
    final detalle = [
      if (pedido.totalCentimos case final total?) total.formatoSoles,
      if (pedido.despacho case final despacho?) despachoLegible(despacho),
    ].join(' · ');

    return FadeTransition(
      opacity: _curva,
      child: SlideTransition(
        position: _posicion,
        // Con el puntero encima no se va: da tiempo a leerlo.
        child: MouseRegion(
          onEnter: (_) => _temporizador?.cancel(),
          onExit: (_) {
            if (!_saliendo) _programar();
          },
          child: Semantics(
            container: true,
            liveRegion: true,
            child: Material(
              color: ColoresPanel.blanco,
              elevation: 8,
              shadowColor: sombraTarjeta,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: ColoresPanel.neutro200),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: paleta.primario100,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.shopping_bag_outlined,
                        size: 20,
                        color: paleta.primarioTexto,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Pedido nuevo #${pedido.numero}',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: ColoresPanel.neutro900,
                            ),
                          ),
                          if (widget.cliente case final cliente?)
                            Text(
                              cliente,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                color: ColoresPanel.neutro700,
                              ),
                            ),
                          if (detalle.isNotEmpty)
                            Text(
                              detalle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: ColoresPanel.neutro500,
                              ),
                            ),
                          const SizedBox(height: 8),
                          FilledButton(
                            onPressed: widget.alVer,
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 40),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                            ),
                            child: const Text('Ver pedido'),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cerrar aviso',
                      onPressed: _salir,
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
