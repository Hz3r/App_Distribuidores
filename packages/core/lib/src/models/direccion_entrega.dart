import 'package:freezed_annotation/freezed_annotation.dart';

part 'direccion_entrega.freezed.dart';
part 'direccion_entrega.g.dart';

/// Dirección de entrega adicional de una bodega, tabla `direcciones_entrega`.
/// La dirección del negocio sigue en `ClienteNegocio.direccion`.
@freezed
abstract class DireccionEntrega with _$DireccionEntrega {
  const factory DireccionEntrega({
    required String id,
    required String distribuidorId,
    required String clienteNegocioId,

    /// Nombre corto para reconocerla: "Almacén", "Local 2".
    required String etiqueta,
    required String direccion,
    String? referencia,
    required DateTime creadoEn,
  }) = _DireccionEntrega;

  factory DireccionEntrega.fromJson(Map<String, dynamic> json) =>
      _$DireccionEntregaFromJson(json);
}
