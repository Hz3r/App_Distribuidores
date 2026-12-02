import 'package:freezed_annotation/freezed_annotation.dart';

import 'enums.dart';

part 'usuario_negocio.freezed.dart';
part 'usuario_negocio.g.dart';

/// Una persona que entra a la app a nombre de una bodega: una fila de la
/// función `usuarios_de_mi_negocio`.
@freezed
abstract class UsuarioNegocio with _$UsuarioNegocio {
  const factory UsuarioNegocio({
    required String perfilId,
    required String nombre,
    String? telefono,

    /// Ruta de su foto en el bucket `avatares`.
    String? avatarRuta,
    required EstadoMembresia estado,

    /// Desde cuándo tiene acceso a la bodega.
    required DateTime desde,
  }) = _UsuarioNegocio;

  factory UsuarioNegocio.fromJson(Map<String, dynamic> json) =>
      _$UsuarioNegocioFromJson(json);
}
