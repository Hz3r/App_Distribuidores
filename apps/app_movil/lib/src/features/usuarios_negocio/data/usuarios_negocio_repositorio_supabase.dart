import 'package:core/core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/usuarios_negocio_repositorio.dart';

/// [UsuariosNegocioRepositorio] sobre Supabase: la función
/// `usuarios_de_mi_negocio`. La RLS no deja a un cliente leer los perfiles de
/// sus compañeros; por eso no es una consulta directa.
class UsuariosNegocioRepositorioSupabase implements UsuariosNegocioRepositorio {
  UsuariosNegocioRepositorioSupabase(this._cliente);

  final SupabaseClient _cliente;

  @override
  Future<List<UsuarioNegocio>> listar({required String distribuidorId}) async {
    final filas = await _cliente.rpc<List<dynamic>>(
      'usuarios_de_mi_negocio',
      params: {'p_distribuidor_id': distribuidorId},
    );
    return [
      for (final fila in filas)
        UsuarioNegocio.fromJson(fila as Map<String, dynamic>),
    ];
  }
}
