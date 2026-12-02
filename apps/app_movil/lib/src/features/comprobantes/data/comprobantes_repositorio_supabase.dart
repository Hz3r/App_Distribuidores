import 'package:core/core.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/comprobantes_repositorio.dart';
import '../domain/foto_comprobante.dart';

/// [ComprobantesRepositorio] sobre Supabase: la foto va al bucket privado
/// `comprobantes` y el aviso, por la función `enviar_comprobante_pago`. La
/// RLS ya limita a la bodega a sus propios comprobantes.
class ComprobantesRepositorioSupabase implements ComprobantesRepositorio {
  ComprobantesRepositorioSupabase(this._cliente);

  static const _bucket = 'comprobantes';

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
  Future<String> subirFoto({
    required String distribuidorId,
    required String clienteId,
    required String nombre,
    required FotoComprobante foto,
  }) async {
    final ruta = rutaDeFoto(
      distribuidorId: distribuidorId,
      clienteId: clienteId,
      nombre: nombre,
      extension: foto.extension,
    );
    await _cliente.storage
        .from(_bucket)
        .uploadBinary(
          ruta,
          foto.bytes,
          // Nadie reemplaza una foto subida: sin `upsert`.
          fileOptions: FileOptions(contentType: foto.tipoContenido),
        );
    return ruta;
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

/// Ruta de la foto en el bucket: `<distribuidor>/<bodega>/<nombre>.<ext>`
/// (`docs/contrato.md`, "Comprobantes de pago").
@visibleForTesting
String rutaDeFoto({
  required String distribuidorId,
  required String clienteId,
  required String nombre,
  required String extension,
}) => '$distribuidorId/$clienteId/$nombre.$extension';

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
