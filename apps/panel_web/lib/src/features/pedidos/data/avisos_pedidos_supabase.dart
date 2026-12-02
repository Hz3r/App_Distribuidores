import 'dart:async';
import 'dart:developer' as developer;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/pedidos_en_vivo.dart';

/// [AvisosPedidos] con Supabase Realtime: escucha `insert` y `update` de las
/// tablas `pedidos` y `comprobantes_pago` filtrados por distribuidor. RLS se
/// aplica igual que a las lecturas, así que solo llega lo que la persona
/// puede ver.
///
/// Cada tabla va en su propio canal. El de `pedidos` es el que dice si hay
/// conexión en vivo; si el de comprobantes no logra suscribirse (por ejemplo,
/// una base que aún no tiene esa tabla), los pedidos siguen llegando solos.
class AvisosPedidosSupabase implements AvisosPedidos {
  AvisosPedidosSupabase(this._cliente);

  final SupabaseClient _cliente;

  @override
  Stream<EventoEnVivo> escuchar(String distribuidorId) {
    RealtimeChannel? canal;
    RealtimeChannel? canalComprobantes;
    late final StreamController<EventoEnVivo> eventos;

    void enviar(EventoEnVivo evento) {
      if (!eventos.isClosed) eventos.add(evento);
    }

    final filtro = PostgresChangeFilter(
      type: PostgresChangeFilterType.eq,
      column: 'distribuidor_id',
      value: distribuidorId,
    );

    // Un comprobante nuevo (insert) o revisado (update): los dos cambian lo
    // que hay por revisar.
    void alComprobante(PostgresChangePayload cambio) {
      if (cambio.newRecord['pedido_id'] case final String pedidoId) {
        enviar(ComprobanteCambiado(pedidoId));
      }
    }

    eventos = StreamController<EventoEnVivo>(
      onListen: () {
        // Nombre único: si se vuelve a escuchar, no choca con el canal
        // anterior mientras este se cierra.
        final sufijo =
            '$distribuidorId-${DateTime.now().microsecondsSinceEpoch}';
        canal = _cliente
            .channel('pedidos-$sufijo')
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
        canalComprobantes = _cliente
            .channel('comprobantes-$sufijo')
            .onPostgresChanges(
              event: PostgresChangeEvent.insert,
              schema: 'public',
              table: 'comprobantes_pago',
              filter: filtro,
              callback: alComprobante,
            )
            .onPostgresChanges(
              event: PostgresChangeEvent.update,
              schema: 'public',
              table: 'comprobantes_pago',
              filter: filtro,
              callback: alComprobante,
            )
            // Su estado no cambia el indicador "En vivo": solo se anota.
            .subscribe((estado, error) {
              if (error != null) {
                developer.log(
                  'La conexión en vivo de comprobantes falló.',
                  name: 'pedidos',
                  error: error,
                );
              }
            });
      },
      onCancel: () async {
        final abiertos = [canal, canalComprobantes];
        canal = null;
        canalComprobantes = null;
        for (final abierto in abiertos) {
          if (abierto != null) await _cliente.removeChannel(abierto);
        }
        await eventos.close();
      },
    );
    return eventos.stream;
  }
}
