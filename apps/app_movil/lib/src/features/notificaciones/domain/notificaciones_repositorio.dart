import 'package:core/core.dart';

/// Notificaciones que se leen de una vez: las más recientes.
const cantidadNotificaciones = 50;

/// Lee y marca las notificaciones de la persona con sesión. La base las
/// crea cuando cambia un pedido de su bodega; la RLS solo le deja leer las
/// suyas.
abstract interface class NotificacionesRepositorio {
  /// Las [cantidad] notificaciones más recientes de la persona en
  /// [distribuidorId], de la más nueva a la más antigua.
  Future<List<Notificacion>> recientes({
    required String distribuidorId,
    int cantidad = cantidadNotificaciones,
  });

  /// Marca como leídas las notificaciones sin leer de la persona en
  /// [distribuidorId] (`marcar_notificaciones_leidas`): solo las de [ids],
  /// o todas si es `null`.
  Future<void> marcarLeidas({
    required String distribuidorId,
    List<String>? ids,
  });

  /// Emite cada vez que llega una notificación nueva para [perfilId],
  /// mientras alguien escuche.
  Stream<void> nuevas({required String perfilId});
}

/// Cuántas de [notificaciones] están sin leer.
int sinLeer(List<Notificacion> notificaciones) =>
    notificaciones.where((n) => !n.leida).length;

/// El número de la insignia de la campana: "3", "9+"; `null` si no hay nada
/// sin leer.
String? textoInsignia(int sinLeer) {
  if (sinLeer <= 0) return null;
  return sinLeer > 9 ? '9+' : '$sinLeer';
}
