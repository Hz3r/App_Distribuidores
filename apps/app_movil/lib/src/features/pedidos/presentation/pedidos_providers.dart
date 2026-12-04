import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../shared/lectura_vigente.dart';
import '../../catalogo/presentation/catalogo_providers.dart';
import '../../inicio/presentation/inicio_providers.dart';
import '../../pagos/presentation/cuenta_providers.dart';
import '../../perfil/presentation/perfil_providers.dart';
import '../../sesion/presentation/sesion_activa.dart';
import '../data/pedidos_repositorio_supabase.dart';
import '../domain/fallo_cancelacion.dart';
import '../domain/pedidos_repositorio.dart';
import 'lista_pedidos.dart';

part 'pedidos_providers.g.dart';

/// Repositorio inyectable; las pruebas lo reemplazan con un doble.
///
/// Es el único lugar de `presentation` de los pedidos que construye la
/// implementación de `data`.
@Riverpod(keepAlive: true)
PedidosRepositorio pedidosRepositorio(Ref ref) =>
    PedidosRepositorioSupabase(supabase);

/// El pedido [id] de la bodega activa, con sus líneas y eventos; `null` si no
/// existe. Se vuelve a leer al cambiar de distribuidor o de bodega. Sin
/// membresía de bodega activa falla con [StateError]. Sin reintentos
/// automáticos.
///
/// Las pantallas solo muestran un pedido de la bodega activa (ver
/// [Pedido.distribuidorId] y [Pedido.clienteId]): al cambiar de membresía,
/// Riverpod conserva el anterior mientras llega el nuevo.
@Riverpod(retry: sinReintentos)
Future<Pedido?> pedidoPorId(Ref ref, String id) async {
  final (:distribuidorId, :clienteId) = ref.watch(
    membresiaActivaProvider.select(
      (m) =>
          (distribuidorId: m?.distribuidorId, clienteId: m?.clienteNegocioId),
    ),
  );
  if (distribuidorId == null || clienteId == null) {
    throw StateError('No hay una bodega activa para leer el pedido.');
  }
  return ref
      .watch(pedidosRepositorioProvider)
      .porId(distribuidorId: distribuidorId, clienteId: clienteId, id: id);
}

/// Lo que cambia cuando se crea o se cancela un pedido: el catálogo (stock),
/// el resumen del inicio, la lista de "Mis pedidos", las cifras del perfil y
/// la cuenta ([invalidarCuenta]: estado de cuenta, pagos y deuda a crédito).
void invalidarTrasPedido(Ref ref) {
  ref
    ..invalidate(catalogoProvider)
    ..invalidate(resumenComprasProvider)
    ..invalidate(listaPedidosProvider)
    ..invalidate(cifrasAnioProvider);
  invalidarCuenta(ref.invalidate);
}

/// Cancela pedidos de la bodega. Un pedido a la vez: mientras hay una
/// cancelación en curso, [state] es `true` y otra se ignora.
@Riverpod(keepAlive: true)
class CancelacionPedido extends _$CancelacionPedido {
  @override
  bool build() {
    ref.watch(membresiaActivaProvider.select((m) => m?.id));
    return false;
  }

  /// Cancela el pedido [pedidoId] con su [motivo] y devuelve el aviso para
  /// la persona; `null` si ya había una cancelación en curso (no hace nada).
  ///
  /// Al cancelar, vuelve a leer el detalle y la lista y lo que cambia con un
  /// pedido ([invalidarTrasPedido]). Si la base dice que ya no se puede
  /// (`P0006`, `42501` o `P0002`), vuelve a leer el detalle, la lista y la
  /// cuenta ([invalidarCuenta]), que ya cambiaron.
  Future<String?> cancelar({
    required String pedidoId,
    required String motivo,
  }) async {
    if (state) return null;
    state = true;
    try {
      await ref
          .read(pedidosRepositorioProvider)
          .cancelar(pedidoId: pedidoId, motivo: motivo);
      ref.invalidate(pedidoPorIdProvider(pedidoId));
      invalidarTrasPedido(ref);
      return avisoPedidoCancelado;
    } catch (error) {
      if (!esCancelacionRechazada(error)) return avisoCancelacionFallida;
      ref
        ..invalidate(pedidoPorIdProvider(pedidoId))
        ..invalidate(listaPedidosProvider);
      // El pedido cambió por otro lado: la deuda también pudo cambiar.
      invalidarCuenta(ref.invalidate);
      return avisoNoSePuedeCancelar;
    } finally {
      if (ref.mounted) state = false;
    }
  }
}
