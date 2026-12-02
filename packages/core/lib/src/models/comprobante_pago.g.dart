// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'comprobante_pago.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ComprobantePago _$ComprobantePagoFromJson(Map<String, dynamic> json) =>
    _ComprobantePago(
      id: json['id'] as String,
      distribuidorId: json['distribuidor_id'] as String,
      pedidoId: json['pedido_id'] as String,
      clienteId: json['cliente_id'] as String,
      montoCentimos: (json['monto_centimos'] as num).toInt(),
      metodo: $enumDecode(_$MetodoPagoEnumMap, json['metodo']),
      numeroOperacion: json['numero_operacion'] as String?,
      imagenRuta: json['imagen_ruta'] as String,
      estado:
          $enumDecodeNullable(_$EstadoComprobanteEnumMap, json['estado']) ??
          EstadoComprobante.pendiente,
      motivoRechazo: json['motivo_rechazo'] as String?,
      pagoId: json['pago_id'] as String?,
      enviadoPor: json['enviado_por'] as String?,
      revisadoPor: json['revisado_por'] as String?,
      revisadoEn: json['revisado_en'] == null
          ? null
          : DateTime.parse(json['revisado_en'] as String),
      creadoEn: DateTime.parse(json['creado_en'] as String),
    );

Map<String, dynamic> _$ComprobantePagoToJson(_ComprobantePago instance) =>
    <String, dynamic>{
      'id': instance.id,
      'distribuidor_id': instance.distribuidorId,
      'pedido_id': instance.pedidoId,
      'cliente_id': instance.clienteId,
      'monto_centimos': instance.montoCentimos,
      'metodo': _$MetodoPagoEnumMap[instance.metodo]!,
      'numero_operacion': instance.numeroOperacion,
      'imagen_ruta': instance.imagenRuta,
      'estado': _$EstadoComprobanteEnumMap[instance.estado]!,
      'motivo_rechazo': instance.motivoRechazo,
      'pago_id': instance.pagoId,
      'enviado_por': instance.enviadoPor,
      'revisado_por': instance.revisadoPor,
      'revisado_en': instance.revisadoEn?.toIso8601String(),
      'creado_en': instance.creadoEn.toIso8601String(),
    };

const _$MetodoPagoEnumMap = {
  MetodoPago.efectivo: 'efectivo',
  MetodoPago.billeteraDigital: 'billetera_digital',
  MetodoPago.transferencia: 'transferencia',
};

const _$EstadoComprobanteEnumMap = {
  EstadoComprobante.pendiente: 'pendiente',
  EstadoComprobante.aprobado: 'aprobado',
  EstadoComprobante.rechazado: 'rechazado',
};
