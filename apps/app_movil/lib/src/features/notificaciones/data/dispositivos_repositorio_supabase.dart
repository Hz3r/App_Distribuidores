import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/push.dart';

/// [DispositivosRepositorio] sobre Supabase: `registrar_dispositivo` y
/// `quitar_dispositivo`.
class DispositivosRepositorioSupabase implements DispositivosRepositorio {
  DispositivosRepositorioSupabase(this._cliente);

  final SupabaseClient _cliente;

  @override
  Future<void> registrar({
    required String token,
    required String plataforma,
  }) async {
    await _cliente.rpc<void>(
      'registrar_dispositivo',
      params: parametrosRegistrarDispositivo(
        token: token,
        plataforma: plataforma,
      ),
    );
  }

  @override
  Future<void> quitar(String token) async {
    await _cliente.rpc<dynamic>(
      'quitar_dispositivo',
      params: {'p_token': token},
    );
  }
}

/// Parámetros de `registrar_dispositivo`.
@visibleForTesting
Map<String, dynamic> parametrosRegistrarDispositivo({
  required String token,
  required String plataforma,
}) => {'p_token': token, 'p_plataforma': plataforma};
