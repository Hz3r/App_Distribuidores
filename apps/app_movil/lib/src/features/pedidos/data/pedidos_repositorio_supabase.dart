import 'package:core/core.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/pedidos_repositorio.dart';

/// [PedidosRepositorio] sobre Supabase: `crear_pedido` por RPC y lecturas de
/// `pedidos`. La RLS ya limita a la bodega a sus propios pedidos; igual se
/// filtra por distribuidor y bodega.
class PedidosRepositorioSupabase implements PedidosRepositorio {
  PedidosRepositorioSupabase(this._cliente);

  final SupabaseClient _cliente;

  @override
  Future<String> crear({
    required String distribuidorId,
    required List<ItemPedido> items,
    required String claveIdempotencia,
    required DespachoPedido despacho,
    required CondicionPago condicion,
    required MetodoPago metodo,
    String? nota,
  }) async {
    final id = await _cliente.rpc<dynamic>(
      'crear_pedido',
      params: parametrosCrearPedido(
        distribuidorId: distribuidorId,
        items: items,
        claveIdempotencia: claveIdempotencia,
        despacho: despacho,
        condicion: condicion,
        metodo: metodo,
        nota: nota,
      ),
    );
    return id as String;
  }

  @override
  Future<String?> idPorClave({
    required String distribuidorId,
    required String clienteId,
    required String claveIdempotencia,
  }) async {
    final fila = await _cliente
        .from('pedidos')
        .select('id')
        .eq('distribuidor_id', distribuidorId)
        .eq('cliente_id', clienteId)
        .eq('clave_idempotencia', claveIdempotencia)
        .maybeSingle();
    return fila?['id'] as String?;
  }

  @override
  Future<Pedido?> porId({
    required String distribuidorId,
    required String clienteId,
    required String id,
  }) async {
    final fila = await _cliente
        .from('pedidos')
        .select('*, items:pedido_items(*), eventos:pedido_eventos(*)')
        .eq('distribuidor_id', distribuidorId)
        .eq('cliente_id', clienteId)
        .eq('id', id)
        .maybeSingle();
    return fila == null ? null : Pedido.fromJson(fila);
  }
}

/// Parámetros de `crear_pedido`. No envía `p_cliente_id`: para una bodega la
/// base usa la de su membresía. Los valores de los enums son los de la base
/// (`docs/contrato.md` sección 2).
@visibleForTesting
Map<String, dynamic> parametrosCrearPedido({
  required String distribuidorId,
  required List<ItemPedido> items,
  required String claveIdempotencia,
  required DespachoPedido despacho,
  required CondicionPago condicion,
  required MetodoPago metodo,
  String? nota,
}) {
  final texto = nota?.trim();
  return {
    'p_distribuidor_id': distribuidorId,
    'p_items': [
      for (final item in items)
        {'presentacion_id': item.presentacionId, 'cantidad': item.cantidad},
    ],
    'p_clave_idempotencia': claveIdempotencia,
    'p_despacho': switch (despacho) {
      DespachoPedido.recojo => 'recojo',
      DespachoPedido.reparto => 'reparto',
    },
    'p_condicion_pago': switch (condicion) {
      CondicionPago.contado => 'contado',
      CondicionPago.credito => 'credito',
    },
    'p_metodo_pago': switch (metodo) {
      MetodoPago.efectivo => 'efectivo',
      MetodoPago.billeteraDigital => 'billetera_digital',
      MetodoPago.transferencia => 'transferencia',
    },
    'p_nota': texto == null || texto.isEmpty ? null : texto,
  };
}
