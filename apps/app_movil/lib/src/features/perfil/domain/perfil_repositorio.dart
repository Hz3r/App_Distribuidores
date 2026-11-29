import 'package:core/core.dart';

/// Lecturas y cambios del perfil de la bodega: cifras del año, el perfil de
/// la persona y la edición de sus datos. Las decisiones (qué se muestra, qué
/// cambió) están en `presentation`, no aquí.
abstract interface class PerfilRepositorio {
  /// Pedidos no cancelados de la bodega [clienteId] en [distribuidorId]
  /// creados desde [desde] (UTC): cuántos son y la suma de sus totales.
  Future<({int pedidos, int compradoCentimos})> cifrasDesde({
    required String distribuidorId,
    required String clienteId,
    required DateTime desde,
  });

  /// El perfil de la persona con sesión, o `null` si no se encuentra.
  Future<Perfil?> miPerfil();

  /// Cambia `perfiles.nombre` de la persona con sesión. Lanza si la base no
  /// cambió ninguna fila.
  Future<void> guardarNombre(String nombre);

  /// Completa los datos de la bodega de la persona en [distribuidorId]
  /// (`completar_datos_negocio`). Solo viajan los campos que no son `null`:
  /// la base no cambia los que llegan vacíos, y [documento] solo se escribe
  /// si estaba vacío.
  Future<void> completarDatos({
    required String distribuidorId,
    String? documento,
    String? direccion,
    String? referencia,
    String? telefono,
  });
}
