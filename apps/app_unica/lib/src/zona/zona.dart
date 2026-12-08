import 'package:core/core.dart';

/// Parte de la app a la que entra una persona.
enum Zona {
  /// App del cliente: pedidos de una bodega o reparto. También es donde se
  /// ingresa, se canjea un código y se explica que una cuenta no tiene acceso.
  cliente,

  /// Panel del distribuidor: administra o vende.
  panel,

  /// Tiene de las dos: elige al entrar.
  elegir,
}

/// Zona de una cuenta según todas sus membresías. Solo cuentan las activas
/// de un distribuidor que la persona puede ver, la misma regla con la que
/// `app_movil` y `panel_web` deciden quién entra.
Zona zonaPara(List<Membresia> membresias) {
  var administra = false;
  var compra = false;
  for (final m in membresias) {
    if (!m.estaActiva || m.distribuidor == null) continue;
    switch (m.rol) {
      case RolMembresia.admin || RolMembresia.vendedor:
        administra = true;
      case RolMembresia.cliente || RolMembresia.repartidor:
        compra = true;
    }
  }
  if (administra && compra) return Zona.elegir;
  return administra ? Zona.panel : Zona.cliente;
}
