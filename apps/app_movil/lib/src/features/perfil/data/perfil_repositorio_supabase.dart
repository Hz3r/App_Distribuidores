import 'dart:developer' as developer;
import 'dart:typed_data';

import 'package:core/core.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../shared/widgets/avatar_persona.dart' show bucketAvatares;
import '../domain/perfil_repositorio.dart';

/// [PerfilRepositorio] sobre Supabase. La RLS ya limita a la bodega a sus
/// propios pedidos y a la persona a su propio perfil; igual se filtra por
/// distribuidor, bodega y usuario.
class PerfilRepositorioSupabase implements PerfilRepositorio {
  PerfilRepositorioSupabase(this._cliente);

  final SupabaseClient _cliente;

  /// Filas por lectura: el máximo que devuelve PostgREST.
  static const _tamanoPagina = 1000;

  @override
  Future<({int pedidos, int compradoCentimos})> cifrasDesde({
    required String distribuidorId,
    required String clienteId,
    required DateTime desde,
  }) async {
    final desdeIso = desde.toUtc().toIso8601String();
    var pedidos = 0;
    var comprado = 0;
    // Una bodega puede pasar de 1000 pedidos en un año: se lee por páginas,
    // con un orden estable, hasta una página incompleta.
    for (var inicio = 0; ; inicio += _tamanoPagina) {
      final filas = await _cliente
          .from('pedidos')
          .select('total_centimos')
          .eq('distribuidor_id', distribuidorId)
          .eq('cliente_id', clienteId)
          .neq('estado', 'cancelado')
          .gte('creado_en', desdeIso)
          .order('creado_en')
          .order('id')
          .range(inicio, inicio + _tamanoPagina - 1);
      for (final fila in filas) {
        pedidos++;
        comprado += (fila['total_centimos'] as num).toInt();
      }
      if (filas.length < _tamanoPagina) break;
    }
    return (pedidos: pedidos, compradoCentimos: comprado);
  }

  @override
  Future<Perfil?> miPerfil() async {
    final usuario = _usuarioId();
    final fila = await _cliente
        .from('perfiles')
        .select()
        .eq('id', usuario)
        .maybeSingle();
    return fila == null ? null : Perfil.fromJson(fila);
  }

  @override
  Future<void> guardarNombre(String nombre) async {
    final filas = await _cliente
        .from('perfiles')
        .update({'nombre': nombre})
        .eq('id', _usuarioId())
        .select('id');
    // Un `update` que la política no permite no da error: no cambia nada.
    if (filas.isEmpty) {
      throw StateError('La base no cambió el nombre del perfil.');
    }
  }

  @override
  Future<String> cambiarFoto({
    required Uint8List bytes,
    required String extension,
    required String tipoMime,
    String? rutaAnterior,
  }) async {
    final usuario = _usuarioId();
    // Un nombre nuevo cada vez: la URL cambia y nadie ve la foto vieja en
    // caché.
    final ruta = rutaAvatar(
      perfilId: usuario,
      marca: DateTime.now().toUtc().millisecondsSinceEpoch,
      extension: extension,
    );
    await _cliente.storage
        .from(bucketAvatares)
        .uploadBinary(
          ruta,
          bytes,
          fileOptions: FileOptions(contentType: tipoMime),
        );
    await _guardarRutaFoto(usuario, ruta);
    await _borrarFoto(rutaAnterior);
    return ruta;
  }

  @override
  Future<void> quitarFoto({String? rutaAnterior}) async {
    await _guardarRutaFoto(_usuarioId(), null);
    await _borrarFoto(rutaAnterior);
  }

  Future<void> _guardarRutaFoto(String usuario, String? ruta) async {
    final filas = await _cliente
        .from('perfiles')
        .update({'avatar_ruta': ruta})
        .eq('id', usuario)
        .select('id');
    if (filas.isEmpty) {
      throw StateError('La base no cambió la foto del perfil.');
    }
  }

  /// La foto anterior ya no se usa. Si no se puede borrar, queda huérfana en
  /// la carpeta de la persona: no afecta a nadie.
  Future<void> _borrarFoto(String? ruta) async {
    if (ruta == null) return;
    try {
      await _cliente.storage.from(bucketAvatares).remove([ruta]);
    } catch (e, st) {
      developer.log(
        'No se pudo borrar la foto de perfil anterior.',
        name: 'perfil',
        error: e,
        stackTrace: st,
      );
    }
  }

  @override
  Future<void> completarDatos({
    required String distribuidorId,
    String? documento,
    String? direccion,
    String? referencia,
    String? telefono,
  }) async {
    await _cliente.rpc<void>(
      'completar_datos_negocio',
      params: parametrosCompletarDatosNegocio(
        distribuidorId: distribuidorId,
        documento: documento,
        direccion: direccion,
        referencia: referencia,
        telefono: telefono,
      ),
    );
  }

  String _usuarioId() {
    final usuario = _cliente.auth.currentUser;
    if (usuario == null) throw StateError('No hay sesión.');
    return usuario.id;
  }
}

/// Parámetros de `completar_datos_negocio`. Solo van los datos que cambian:
/// la función deja intacto el que no se envía.
@visibleForTesting
Map<String, dynamic> parametrosCompletarDatosNegocio({
  required String distribuidorId,
  String? documento,
  String? direccion,
  String? referencia,
  String? telefono,
}) => {
  'p_distribuidor_id': distribuidorId,
  'p_documento': ?documento,
  'p_direccion': ?direccion,
  'p_referencia': ?referencia,
  'p_telefono': ?telefono,
};

/// Ruta de una foto de perfil: `<perfil>/foto-<marca>.<extension>`. La base
/// solo acepta rutas dentro de la carpeta de la propia persona.
@visibleForTesting
String rutaAvatar({
  required String perfilId,
  required int marca,
  required String extension,
}) => '$perfilId/foto-$marca.$extension';
