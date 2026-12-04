import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/rutas.dart';
import '../../../shared/lectura_vigente.dart';
import '../../../shared/tema_app.dart';
import '../../catalogo/presentation/widgets/mensaje_estado.dart';
import '../../inicio/presentation/inicio_providers.dart';
import '../domain/filtro_pedidos.dart';
import 'accion_repetir.dart';
import 'lista_pedidos.dart';
import 'widgets/tarjeta_pedido.dart';
import '../../usuarios_negocio/presentation/usuarios_negocio_providers.dart';
import '../domain/autor_pedido.dart';

/// "Mis pedidos": la lista paginada de la bodega con filtros por estado,
/// "Repetir" y "Ver detalle". Se refresca deslizando hacia abajo y al tocar
/// la pestaña.
class PedidosScreen extends ConsumerWidget {
  const PedidosScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filtro = ref.watch(filtroPedidosActualProvider);
    return Scaffold(
      backgroundColor: ColoresApp.fondoPantalla,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Text(
                'Mis pedidos',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            _FilaFiltros(
              elegido: filtro,
              alElegir: ref.read(filtroPedidosActualProvider.notifier).fijar,
            ),
            const Expanded(child: _Contenido()),
          ],
        ),
      ),
    );
  }
}

class _FilaFiltros extends StatelessWidget {
  const _FilaFiltros({required this.elegido, required this.alElegir});

  final FiltroPedidos elegido;
  final ValueChanged<FiltroPedidos> alElegir;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          for (final filtro in FiltroPedidos.values) ...[
            if (filtro != FiltroPedidos.values.first) const SizedBox(width: 8),
            _Chip(
              filtro: filtro,
              activo: filtro == elegido,
              alElegir: alElegir,
            ),
          ],
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.filtro,
    required this.activo,
    required this.alElegir,
  });

  final FiltroPedidos filtro;
  final bool activo;
  final ValueChanged<FiltroPedidos> alElegir;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(filtro.etiqueta),
      selected: activo,
      showCheckmark: false,
      onSelected: (_) => alElegir(filtro),
      backgroundColor: Colors.white,
      selectedColor: context.marca.primario,
      labelStyle: TextStyle(
        color: activo ? context.marca.sobrePrimario : ColoresApp.texto,
        fontWeight: FontWeight.w600,
      ),
      side: BorderSide(
        color: activo ? context.marca.primario : ColoresApp.borde,
      ),
      shape: const StadiumBorder(),
    );
  }
}

class _Contenido extends ConsumerWidget {
  const _Contenido();

  /// Vuelve a pedir la lista desde el principio para el deslizar hacia
  /// abajo. Si falla, se sigue mostrando lo que había y [build] lo avisa.
  Future<void> _recargar(WidgetRef ref) async {
    ref.invalidate(listaPedidosProvider);
    try {
      await ref.read(listaPedidosProvider.future);
    } catch (_) {
      // El aviso lo da el oyente de [build].
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (:lectura, :pagina) = observarPedidos(ref);
    final filtro = ref.watch(filtroPedidosActualProvider);

    // Cualquier refresco que falle con pedidos ya cargados (deslizar, tocar
    // la pestaña, tras cancelar) conserva la lista y lo avisa.
    ref.listen(listaPedidosProvider, (_, lectura) {
      if (pagina == null || lectura.isLoading) return;
      if (!lectura.hasError || !lectura.hasValue) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('No se pudieron actualizar tus pedidos.'),
          ),
        );
    });

    if (pagina == null) {
      return !lectura.mostrarError
          ? const Center(child: CircularProgressIndicator())
          : MensajeEstado(
              icono: Icons.cloud_off_outlined,
              mensaje: 'No pudimos cargar tus pedidos.',
              accion: 'Reintentar',
              alAccion: () => ref.invalidate(listaPedidosProvider),
            );
    }

    final Widget cuerpo;
    if (pagina.pedidos.isEmpty) {
      cuerpo = filtro == FiltroPedidos.todos
          ? MensajeEstado(
              icono: Icons.inventory_2_outlined,
              mensaje: 'Aún no tienes pedidos',
              accion: 'Ir al catálogo',
              alAccion: () => context.go(AppRutas.catalogo),
            )
          : const MensajeEstado(
              icono: Icons.inventory_2_outlined,
              mensaje: 'No hay pedidos en este estado',
            );
    } else {
      final ahora = ref.watch(relojProvider)();
      cuerpo = ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: pagina.pedidos.length + (pagina.hayMas ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          if (i == pagina.pedidos.length) {
            return _CargarMas(
              // Si un refresco falló, la página vieja puede traer el giro encendido.
              cargando: pagina.cargandoMas && !lectura.hasError,
              alCargar: () async {
                final ok = await ref
                    .read(listaPedidosProvider.notifier)
                    .cargarMas();
                if (!ok && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('No pudimos cargar más pedidos.'),
                    ),
                  );
                }
              },
            );
          }
          final pedido = pagina.pedidos[i];
          final autor = observarAutorDePedido(ref, pedido.creadoPor);
          return TarjetaPedido(
            pedido: pedido,
            ahora: ahora,
            autor: autor == null ? null : autorEnLista(autor),
            alRepetir: () => repetirEnCarrito(context, ref, pedido),
            alVerDetalle: () => context.go(AppRutas.detallePedido(pedido.id)),
          );
        },
      );
    }
    return RefreshIndicator(onRefresh: () => _recargar(ref), child: cuerpo);
  }
}

class _CargarMas extends StatelessWidget {
  const _CargarMas({required this.cargando, required this.alCargar});

  final bool cargando;
  final VoidCallback alCargar;

  @override
  Widget build(BuildContext context) {
    if (cargando) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return OutlinedButton(onPressed: alCargar, child: const Text('Cargar más'));
  }
}
