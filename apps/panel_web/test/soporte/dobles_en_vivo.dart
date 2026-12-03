import 'dart:async';

import 'package:panel_web/src/features/pedidos/domain/pedidos_en_vivo.dart';

/// Doble de [AvisosPedidos]: la prueba emite los eventos con [emitir].
class AvisosDoble implements AvisosPedidos {
  final _eventos = StreamController<EventoEnVivo>.broadcast();

  /// Distribuidores que se escucharon, en orden.
  final escuchados = <String>[];

  /// `true` mientras alguien escucha.
  bool get escuchando => _eventos.hasListener;

  @override
  Stream<EventoEnVivo> escuchar(String distribuidorId) {
    escuchados.add(distribuidorId);
    return _eventos.stream;
  }

  void emitir(EventoEnVivo evento) => _eventos.add(evento);
}
