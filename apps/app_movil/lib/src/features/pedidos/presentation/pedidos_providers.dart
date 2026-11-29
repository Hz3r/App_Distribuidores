import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../shared/lectura_vigente.dart';
import '../../carrito/presentation/carrito_providers.dart';
import '../../catalogo/presentation/catalogo_providers.dart';
import '../../inicio/presentation/inicio_providers.dart';
import '../../sesion/presentation/sesion_activa.dart';
import '../data/pedidos_repositorio_supabase.dart';
import '../domain/pedidos_repositorio.dart';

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

/// Lo que cambia cuando se crea un pedido: el catálogo (stock), el resumen
/// del inicio y la deuda a crédito. Las demás pantallas de pedidos suman aquí
/// lo suyo.
void invalidarTrasPedido(Ref ref) {
  ref
    ..invalidate(catalogoProvider)
    ..invalidate(resumenComprasProvider)
    ..invalidate(deudaCreditoProvider);
}
