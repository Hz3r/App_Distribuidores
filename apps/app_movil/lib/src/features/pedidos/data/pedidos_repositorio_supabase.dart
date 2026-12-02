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
    String? direccionEntregaId,
    String? comprobanteRuta,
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
        direccionEntregaId: direccionEntregaId,
        comprobanteRuta: comprobanteRuta,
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

  @override
  Future<List<Pedido>> listar({
    required String distribuidorId,
    required String clienteId,
    Set<EstadoPedido>? estados,
    required int desde,
    int cantidad = tamanoPaginaPedidos,
  }) async {
    var consulta = _cliente
        .from('pedidos')
        .select('*, items:pedido_items(*)')
        .eq('distribuidor_id', distribuidorId)
        .eq('cliente_id', clienteId);
    if (estados != null && estados.isNotEmpty) {
      consulta = consulta.inFilter('estado', [
        for (final e in estados) valorEstadoPedido(e),
      ]);
    }
    final filas = await consulta
        .order('creado_en', ascending: false)
        .order('id', ascending: false)
        .range(desde, desde + cantidad - 1);
    return filas.map(Pedido.fromJson).toList();
  }

  @override
  Future<void> cancelar({
    required String pedidoId,
    required String motivo,
  }) async {
    await _cliente.rpc<dynamic>(
      'cambiar_estado_pedido',
      params: parametrosCancelarPedido(pedidoId: pedidoId, motivo: motivo),
    );
  }
}

/// Valor de [estado] en la base (`docs/contrato.md` sección 2).
@visibleForTesting
String valorEstadoPedido(EstadoPedido estado) => switch (estado) {
  EstadoPedido.recibido => 'recibido',
  EstadoPedido.confirmado => 'confirmado',
  EstadoPedido.enCamino => 'en_camino',
  EstadoPedido.listoRecojo => 'listo_recojo',
  EstadoPedido.entregado => 'entregado',
  EstadoPedido.cancelado => 'cancelado',
};

/// Parámetros de `cambiar_estado_pedido` para cancelar: el motivo va como
/// nota, sin espacios sobrantes.
@visibleForTesting
Map<String, dynamic> parametrosCancelarPedido({
  required String pedidoId,
  required String motivo,
}) => {
  'p_pedido_id': pedidoId,
  'p_estado': valorEstadoPedido(EstadoPedido.cancelado),
  'p_nota': motivo.trim(),
};

/// Parámetros de `crear_pedido`. No envía `p_cliente_id`: para una bodega la
/// base usa la de su membresía. Los valores de los enums son los de la base
/// (`docs/contrato.md` sección 2). La dirección elegida y el comprobante
/// solo viajan si existen: sin ellos la base usa la dirección del negocio y
/// no guarda comprobante.
@visibleForTesting
Map<String, dynamic> parametrosCrearPedido({
  required String distribuidorId,
  required List<ItemPedido> items,
  required String claveIdempotencia,
  required DespachoPedido despacho,
  required CondicionPago condicion,
  required MetodoPago metodo,
  String? nota,
  String? direccionEntregaId,
  String? comprobanteRuta,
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
    'p_direccion_entrega_id': ?direccionEntregaId,
    'p_comprobante_ruta': ?comprobanteRuta,
  };
}
