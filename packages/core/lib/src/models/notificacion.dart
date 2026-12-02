import 'package:freezed_annotation/freezed_annotation.dart';

part 'notificacion.freezed.dart';
part 'notificacion.g.dart';

/// Aviso para una persona, tabla `notificaciones`. Los crea la base cuando
/// cambia un pedido de su bodega.
@freezed
abstract class Notificacion with _$Notificacion {
  const Notificacion._();

  const factory Notificacion({
    required String id,
    required String distribuidorId,
    required String perfilId,

    /// Pedido del que habla, si habla de uno.
    String? pedidoId,
    required String titulo,
    @Default('') String cuerpo,
    DateTime? leidaEn,
    required DateTime creadoEn,
  }) = _Notificacion;

  factory Notificacion.fromJson(Map<String, dynamic> json) =>
      _$NotificacionFromJson(json);

  /// `true` si la persona ya la vio.
  bool get leida => leidaEn != null;
}
