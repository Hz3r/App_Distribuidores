import 'package:freezed_annotation/freezed_annotation.dart';

import 'enums.dart';

part 'comprobante_pago.freezed.dart';
part 'comprobante_pago.g.dart';

/// Aviso de la bodega de que ya pagó un pedido, con la foto del comprobante.
/// Tabla `comprobantes_pago`. Monto en céntimos: es lo que la bodega dijo
/// haber pagado; lo cobrado de verdad está en el pago ([pagoId]).
@freezed
abstract class ComprobantePago with _$ComprobantePago {
  const factory ComprobantePago({
    required String id,
    required String distribuidorId,
    required String pedidoId,
    required String clienteId,
    required int montoCentimos,
    required MetodoPago metodo,
    String? numeroOperacion,

    /// Ruta de la foto en el bucket privado `comprobantes`. Se muestra con
    /// una URL firmada.
    required String imagenRuta,
    @Default(EstadoComprobante.pendiente) EstadoComprobante estado,
    String? motivoRechazo,
    String? pagoId,
    String? enviadoPor,
    String? revisadoPor,
    DateTime? revisadoEn,
    required DateTime creadoEn,
  }) = _ComprobantePago;

  factory ComprobantePago.fromJson(Map<String, dynamic> json) =>
      _$ComprobantePagoFromJson(json);
}
