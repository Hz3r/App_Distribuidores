import 'dart:typed_data';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../pedidos/domain/clave_idempotencia.dart';
import '../domain/comprobantes_repositorio.dart';

/// Bucket privado de los comprobantes (`docs/contrato.md`, migración 10).
const bucketComprobantes = 'comprobantes';

/// [ComprobantesRepositorio] sobre Supabase Storage. Las políticas del bucket
/// solo dejan a la bodega subir a su propia carpeta.
class ComprobantesRepositorioSupabase implements ComprobantesRepositorio {
  ComprobantesRepositorioSupabase(this._cliente);

  final SupabaseClient _cliente;

  @override
  Future<String> subir({
    required String distribuidorId,
    required String clienteId,
    required Uint8List bytes,
    required String extension,
    required String tipoMime,
  }) async {
    final ruta = rutaComprobante(
      distribuidorId: distribuidorId,
      clienteId: clienteId,
      nombre: nuevaClaveIdempotencia(),
      extension: extension,
    );
    await _cliente.storage
        .from(bucketComprobantes)
        .uploadBinary(
          ruta,
          bytes,
          fileOptions: FileOptions(contentType: tipoMime),
        );
    return ruta;
  }
}

/// Ruta de un comprobante: `<distribuidor>/<bodega>/<nombre>.<extension>`.
/// `crear_pedido` solo acepta los de la carpeta de la bodega que pide.
@visibleForTesting
String rutaComprobante({
  required String distribuidorId,
  required String clienteId,
  required String nombre,
  required String extension,
}) => '$distribuidorId/$clienteId/$nombre.$extension';
