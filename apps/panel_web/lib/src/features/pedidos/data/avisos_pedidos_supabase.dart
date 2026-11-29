import 'dart:async';
import 'dart:developer' as developer;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/pedidos_en_vivo.dart';

/// [AvisosPedidos] con Supabase Realtime: escucha `insert` y `update` de la
/// tabla `pedidos` filtrados por distribuidor. RLS se aplica igual que a las
/// lecturas, así que solo llegan pedidos que la persona puede ver.
class AvisosPedidosSupabase implements AvisosPedidos {
  AvisosPedidosSupabase(this._cliente);

  final SupabaseClient _cliente;

  @override
  Stream<EventoEnVivo> escuchar(String distribuidorId) {
    RealtimeChannel? canal;
    late final StreamController<EventoEnVivo> eventos;

    void enviar(EventoEnVivo evento) {
      if (!eventos.isClosed) eventos.add(evento);
    }

    final filtro = PostgresChangeFilter(
      type: PostgresChangeFilterType.eq,
      column: 'distribuidor_id',
      value: distribuidorId,
    );

    eventos = StreamController<EventoEnVivo>(
      onListen: () {
        canal = _cliente
            // Nombre único: si se vuelve a escuchar, no choca con el canal
            // anterior mientras este se cierra.
            .channel(
              'pedidos-$distribuidorId-${DateTime.now().microsecondsSinceEpoch}',
            )
            .onPostgresChanges(
              event: PostgresChangeEvent.insert,
              schema: 'public',
              table: 'pedidos',
              filter: filtro,
              callback: (cambio) {
                final nuevo = pedidoNuevoDesde(cambio.newRecord);
                if (nuevo != null) enviar(nuevo);
              },
            )
            .onPostgresChanges(
              event: PostgresChangeEvent.update,
              schema: 'public',
              table: 'pedidos',
              filter: filtro,
              callback: (cambio) {
                if (cambio.newRecord['id'] case final String id) {
                  enviar(PedidoCambiado(id));
                }
              },
            )
            .subscribe((estado, error) {
              if (error != null) {
                developer.log(
                  'La conexión en vivo de pedidos falló.',
                  name: 'pedidos',
                  error: error,
                );
              }
              enviar(
                ConexionEnVivo(
                  conectada: estado == RealtimeSubscribeStatus.subscribed,
                ),
              );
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
