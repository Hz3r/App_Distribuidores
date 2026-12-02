// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notificacion.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Notificacion _$NotificacionFromJson(Map<String, dynamic> json) =>
    _Notificacion(
      id: json['id'] as String,
      distribuidorId: json['distribuidor_id'] as String,
      perfilId: json['perfil_id'] as String,
      pedidoId: json['pedido_id'] as String?,
      titulo: json['titulo'] as String,
      cuerpo: json['cuerpo'] as String? ?? '',
      leidaEn: json['leida_en'] == null
          ? null
          : DateTime.parse(json['leida_en'] as String),
      creadoEn: DateTime.parse(json['creado_en'] as String),
    );

Map<String, dynamic> _$NotificacionToJson(_Notificacion instance) =>
    <String, dynamic>{
      'id': instance.id,
      'distribuidor_id': instance.distribuidorId,
      'perfil_id': instance.perfilId,
      'pedido_id': instance.pedidoId,
      'titulo': instance.titulo,
      'cuerpo': instance.cuerpo,
      'leida_en': instance.leidaEn?.toIso8601String(),
      'creado_en': instance.creadoEn.toIso8601String(),
    };
