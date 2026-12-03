import 'package:core/core.dart';

/// Lee quiénes entran a la app a nombre de la bodega de la persona.
abstract interface class UsuariosNegocioRepositorio {
  /// Las personas con acceso a la bodega de quien llama en [distribuidorId]
  /// (`usuarios_de_mi_negocio`), de la más antigua a la más nueva.
  Future<List<UsuarioNegocio>> listar({required String distribuidorId});
}
