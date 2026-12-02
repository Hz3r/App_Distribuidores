// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'direccion_entrega.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_DireccionEntrega _$DireccionEntregaFromJson(Map<String, dynamic> json) =>
    _DireccionEntrega(
      id: json['id'] as String,
      distribuidorId: json['distribuidor_id'] as String,
      clienteNegocioId: json['cliente_negocio_id'] as String,
      etiqueta: json['etiqueta'] as String,
      direccion: json['direccion'] as String,
      referencia: json['referencia'] as String?,
      creadoEn: DateTime.parse(json['creado_en'] as String),
    );

Map<String, dynamic> _$DireccionEntregaToJson(_DireccionEntrega instance) =>
    <String, dynamic>{
      'id': instance.id,
      'distribuidor_id': instance.distribuidorId,
      'cliente_negocio_id': instance.clienteNegocioId,
      'etiqueta': instance.etiqueta,
      'direccion': instance.direccion,
      'referencia': instance.referencia,
      'creado_en': instance.creadoEn.toIso8601String(),
    };
