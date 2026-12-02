import 'package:core/core.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/avisos_pago_repositorio.dart';

/// [AvisosPagoRepositorio] sobre Supabase: lee `comprobantes_pago` y avisa
/// con la función `enviar_comprobante_pago`. La RLS ya limita a la bodega a
/// sus propios comprobantes.
class AvisosPagoRepositorioSupabase implements AvisosPagoRepositorio {
  AvisosPagoRepositorioSupabase(this._cliente);

  final SupabaseClient _cliente;

  @override
  Future<List<ComprobantePago>> dePedido(String pedidoId) async {
    final filas = await _cliente
        .from('comprobantes_pago')
        .select()
        .eq('pedido_id', pedidoId)
        .order('creado_en', ascending: false);
    return filas.map(ComprobantePago.fromJson).toList();
  }

  @override
  Future<String> enviar({
    required String pedidoId,
    required int montoCentimos,
    required MetodoPago metodo,
    required String imagenRuta,
    String? numeroOperacion,
  }) async {
    final id = await _cliente.rpc<dynamic>(
      'enviar_comprobante_pago',
      params: parametrosEnviarComprobante(
        pedidoId: pedidoId,
        montoCentimos: montoCentimos,
        metodo: metodo,
        imagenRuta: imagenRuta,
        numeroOperacion: numeroOperacion,
      ),
    );
    return id as String;
  }
}

/// Parámetros de `enviar_comprobante_pago`. El número de operación en blanco
/// va como `null`.
@visibleForTesting
Map<String, dynamic> parametrosEnviarComprobante({
  required String pedidoId,
  required int montoCentimos,
  required MetodoPago metodo,
  required String imagenRuta,
  String? numeroOperacion,
}) {
  final operacion = numeroOperacion?.trim() ?? '';
  return {
    'p_pedido_id': pedidoId,
    'p_monto_centimos': montoCentimos,
    'p_metodo': switch (metodo) {
      MetodoPago.efectivo => 'efectivo',
      MetodoPago.billeteraDigital => 'billetera_digital',
      MetodoPago.transferencia => 'transferencia',
    },
    'p_imagen_ruta': imagenRuta,
    'p_numero_operacion': operacion.isEmpty ? null : operacion,
  };
}
