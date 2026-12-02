import 'dart:async';
import 'dart:developer' as developer;

import 'package:core/core.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/notificaciones_repositorio.dart';

/// [NotificacionesRepositorio] sobre Supabase: lee `notificaciones`, marca
/// con `marcar_notificaciones_leidas` y escucha las nuevas por Realtime.
class NotificacionesRepositorioSupabase implements NotificacionesRepositorio {
  NotificacionesRepositorioSupabase(this._cliente);

  final SupabaseClient _cliente;

  @override
  Future<List<Notificacion>> recientes({
    required String distribuidorId,
    int cantidad = cantidadNotificaciones,
  }) async {
    final usuario = _cliente.auth.currentUser;
    if (usuario == null) throw StateError('No hay sesión.');
    final filas = await _cliente
        .from('notificaciones')
        .select()
        .eq('distribuidor_id', distribuidorId)
        .eq('perfil_id', usuario.id)
        .order('creado_en', ascending: false)
        .order('id', ascending: false)
        .limit(cantidad);
    return filas.map(Notificacion.fromJson).toList();
  }

  @override
  Future<void> marcarLeidas({
    required String distribuidorId,
    List<String>? ids,
  }) async {
    await _cliente.rpc<dynamic>(
      'marcar_notificaciones_leidas',
      params: parametrosMarcarLeidas(distribuidorId: distribuidorId, ids: ids),
    );
  }

  @override
  Stream<void> nuevas({required String perfilId}) {
    late final StreamController<void> eventos;
    RealtimeChannel? canal;
    eventos = StreamController<void>(
      onListen: () {
        canal = _cliente
            // Nombre único: si se vuelve a escuchar, no choca con el canal
            // anterior mientras este se cierra.
            .channel(
              'notificaciones-$perfilId-'
              '${DateTime.now().microsecondsSinceEpoch}',
            )
            .onPostgresChanges(
              event: PostgresChangeEvent.insert,
              schema: 'public',
              table: 'notificaciones',
              filter: PostgresChangeFilter(
                type: PostgresChangeFilterType.eq,
                column: 'perfil_id',
                value: perfilId,
              ),
              callback: (_) {
                if (!eventos.isClosed) eventos.add(null);
              },
            )
            .subscribe((estado, error) {
              if (error != null) {
                developer.log(
                  'La conexión en vivo de notificaciones falló.',
                  name: 'notificaciones',
                  error: error,
                );
              }
            });
      },
      onCancel: () async {
        final abierto = canal;
        canal = null;
        if (abierto != null) await _cliente.removeChannel(abierto);
        await eventos.close();
      },
    );
    return eventos.stream;
  }
}

/// Parámetros de `marcar_notificaciones_leidas`. Sin [ids] marca todas.
@visibleForTesting
Map<String, dynamic> parametrosMarcarLeidas({
  required String distribuidorId,
  List<String>? ids,
}) => {'p_distribuidor_id': distribuidorId, 'p_ids': ?ids};
