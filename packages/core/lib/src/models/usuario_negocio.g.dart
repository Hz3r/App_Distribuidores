// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'usuario_negocio.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_UsuarioNegocio _$UsuarioNegocioFromJson(Map<String, dynamic> json) =>
    _UsuarioNegocio(
      perfilId: json['perfil_id'] as String,
      nombre: json['nombre'] as String,
      telefono: json['telefono'] as String?,
      avatarRuta: json['avatar_ruta'] as String?,
      estado: $enumDecode(_$EstadoMembresiaEnumMap, json['estado']),
      desde: DateTime.parse(json['desde'] as String),
    );

Map<String, dynamic> _$UsuarioNegocioToJson(_UsuarioNegocio instance) =>
    <String, dynamic>{
      'perfil_id': instance.perfilId,
      'nombre': instance.nombre,
      'telefono': instance.telefono,
      'avatar_ruta': instance.avatarRuta,
      'estado': _$EstadoMembresiaEnumMap[instance.estado]!,
      'desde': instance.desde.toIso8601String(),
    };

const _$EstadoMembresiaEnumMap = {
  EstadoMembresia.activa: 'activa',
  EstadoMembresia.suspendida: 'suspendida',
};
