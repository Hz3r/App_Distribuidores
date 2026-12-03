import 'package:core/core.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/direcciones_repositorio.dart';

/// [DireccionesRepositorio] sobre Supabase: lee y escribe
/// `direcciones_entrega`. La RLS ya limita a la bodega a las suyas; igual se
/// filtra por distribuidor y bodega.
class DireccionesRepositorioSupabase implements DireccionesRepositorio {
  DireccionesRepositorioSupabase(this._cliente);

  final SupabaseClient _cliente;

  @override
  Future<List<DireccionEntrega>> listar({
    required String distribuidorId,
    required String clienteId,
  }) async {
    final filas = await _cliente
        .from('direcciones_entrega')
        .select()
        .eq('distribuidor_id', distribuidorId)
        .eq('cliente_negocio_id', clienteId)
        .order('creado_en')
        .order('id');
    return filas.map(DireccionEntrega.fromJson).toList();
  }

  @override
  Future<DireccionEntrega> crear({
    required String distribuidorId,
    required String clienteId,
    required String etiqueta,
    required String direccion,
    String? referencia,
  }) async {
    final fila = await _cliente
        .from('direcciones_entrega')
        .insert({
          'distribuidor_id': distribuidorId,
          'cliente_negocio_id': clienteId,
          ...camposDireccion(
            etiqueta: etiqueta,
            direccion: direccion,
            referencia: referencia,
          ),
        })
        .select()
        .single();
    return DireccionEntrega.fromJson(fila);
  }

  @override
  Future<DireccionEntrega> actualizar({
    required String id,
    required String etiqueta,
    required String direccion,
    String? referencia,
  }) async {
    final filas = await _cliente
        .from('direcciones_entrega')
        .update(
          camposDireccion(
            etiqueta: etiqueta,
            direccion: direccion,
            referencia: referencia,
          ),
        )
        .eq('id', id)
        .select();
    // Un `update` que la política no permite no da error: no cambia nada.
    if (filas.isEmpty) {
      throw StateError('La base no cambió la dirección de entrega.');
    }
    return DireccionEntrega.fromJson(filas.first);
  }

  @override
  Future<void> eliminar(String id) async {
    await _cliente.from('direcciones_entrega').delete().eq('id', id);
  }
}

/// Las columnas que la bodega escribe, sin espacios sobrantes. Una
/// referencia en blanco se guarda como `null`.
@visibleForTesting
Map<String, dynamic> camposDireccion({
  required String etiqueta,
  required String direccion,
  String? referencia,
}) {
  final texto = referencia?.trim() ?? '';
  return {
    'etiqueta': etiqueta.trim(),
    'direccion': direccion.trim(),
    'referencia': texto.isEmpty ? null : texto,
  };
}
