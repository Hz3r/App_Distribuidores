import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/credito_repositorio.dart';

/// [CreditoRepositorio] sobre Supabase: lee `pedidos`. La RLS ya limita a la
/// bodega a sus propios pedidos; igual se filtra por distribuidor y bodega.
class CreditoRepositorioSupabase implements CreditoRepositorio {
  CreditoRepositorioSupabase(this._cliente);

  final SupabaseClient _cliente;

  /// PostgREST devuelve como máximo 1000 filas por lectura.
  static const _porPagina = 1000;

  @override
  Future<int> deuda({
    required String distribuidorId,
    required String clienteId,
  }) async {
    var suma = 0;
    var desde = 0;
    while (true) {
      final filas = await _cliente
          .from('pedidos')
          .select('saldo_pendiente_centimos')
          .eq('distribuidor_id', distribuidorId)
          .eq('cliente_id', clienteId)
          .eq('condicion_pago', 'credito')
          .neq('estado', 'cancelado')
          .gt('saldo_pendiente_centimos', 0)
          .order('id')
          .range(desde, desde + _porPagina - 1);
      for (final fila in filas) {
        suma += (fila['saldo_pendiente_centimos'] as num).toInt();
      }
      if (filas.length < _porPagina) return suma;
      desde += _porPagina;
    }
  }
}
