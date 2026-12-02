// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'notificacion.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Notificacion {

 String get id; String get distribuidorId; String get perfilId;/// Pedido del que habla, si habla de uno.
 String? get pedidoId; String get titulo; String get cuerpo; DateTime? get leidaEn; DateTime get creadoEn;
/// Create a copy of Notificacion
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NotificacionCopyWith<Notificacion> get copyWith => _$NotificacionCopyWithImpl<Notificacion>(this as Notificacion, _$identity);

  /// Serializes this Notificacion to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Notificacion;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Notificacion&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.distribuidorId, _this.distribuidorId) || other.distribuidorId == _this.distribuidorId)&&(identical(other.perfilId, _this.perfilId) || other.perfilId == _this.perfilId)&&(identical(other.pedidoId, _this.pedidoId) || other.pedidoId == _this.pedidoId)&&(identical(other.titulo, _this.titulo) || other.titulo == _this.titulo)&&(identical(other.cuerpo, _this.cuerpo) || other.cuerpo == _this.cuerpo)&&(identical(other.leidaEn, _this.leidaEn) || other.leidaEn == _this.leidaEn)&&(identical(other.creadoEn, _this.creadoEn) || other.creadoEn == _this.creadoEn));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Notificacion;
  return Object.hash(runtimeType,_this.id,_this.distribuidorId,_this.perfilId,_this.pedidoId,_this.titulo,_this.cuerpo,_this.leidaEn,_this.creadoEn);
}

@override
String toString() {
  final _this = this as Notificacion;
  return 'Notificacion(id: ${_this.id}, distribuidorId: ${_this.distribuidorId}, perfilId: ${_this.perfilId}, pedidoId: ${_this.pedidoId}, titulo: ${_this.titulo}, cuerpo: ${_this.cuerpo}, leidaEn: ${_this.leidaEn}, creadoEn: ${_this.creadoEn})';
}


}

/// @nodoc
abstract mixin class $NotificacionCopyWith<$Res>  {
  factory $NotificacionCopyWith(Notificacion value, $Res Function(Notificacion) _then) = _$NotificacionCopyWithImpl;
@useResult
$Res call({
 String id, String distribuidorId, String perfilId, String? pedidoId, String titulo, String cuerpo, DateTime? leidaEn, DateTime creadoEn
});




}
/// @nodoc
class _$NotificacionCopyWithImpl<$Res>
    implements $NotificacionCopyWith<$Res> {
  _$NotificacionCopyWithImpl(this._self, this._then);

  final Notificacion _self;
  final $Res Function(Notificacion) _then;

/// Create a copy of Notificacion
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? distribuidorId = null,Object? perfilId = null,Object? pedidoId = freezed,Object? titulo = null,Object? cuerpo = null,Object? leidaEn = freezed,Object? creadoEn = null,}) {
  return _then(Notificacion(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,distribuidorId: null == distribuidorId ? _self.distribuidorId : distribuidorId // ignore: cast_nullable_to_non_nullable
as String,perfilId: null == perfilId ? _self.perfilId : perfilId // ignore: cast_nullable_to_non_nullable
as String,pedidoId: freezed == pedidoId ? _self.pedidoId : pedidoId // ignore: cast_nullable_to_non_nullable
as String?,titulo: null == titulo ? _self.titulo : titulo // ignore: cast_nullable_to_non_nullable
as String,cuerpo: null == cuerpo ? _self.cuerpo : cuerpo // ignore: cast_nullable_to_non_nullable
as String,leidaEn: freezed == leidaEn ? _self.leidaEn : leidaEn // ignore: cast_nullable_to_non_nullable
as DateTime?,creadoEn: null == creadoEn ? _self.creadoEn : creadoEn // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [Notificacion].
extension NotificacionPatterns on Notificacion {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Notificacion value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Notificacion() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Notificacion value)  $default,){
final _that = this;
switch (_that) {
case _Notificacion():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Notificacion value)?  $default,){
final _that = this;
switch (_that) {
case _Notificacion() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String distribuidorId,  String perfilId,  String? pedidoId,  String titulo,  String cuerpo,  DateTime? leidaEn,  DateTime creadoEn)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Notificacion() when $default != null:
return $default(_that.id,_that.distribuidorId,_that.perfilId,_that.pedidoId,_that.titulo,_that.cuerpo,_that.leidaEn,_that.creadoEn);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String distribuidorId,  String perfilId,  String? pedidoId,  String titulo,  String cuerpo,  DateTime? leidaEn,  DateTime creadoEn)  $default,) {final _that = this;
switch (_that) {
case _Notificacion():
return $default(_that.id,_that.distribuidorId,_that.perfilId,_that.pedidoId,_that.titulo,_that.cuerpo,_that.leidaEn,_that.creadoEn);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String distribuidorId,  String perfilId,  String? pedidoId,  String titulo,  String cuerpo,  DateTime? leidaEn,  DateTime creadoEn)?  $default,) {final _that = this;
switch (_that) {
case _Notificacion() when $default != null:
return $default(_that.id,_that.distribuidorId,_that.perfilId,_that.pedidoId,_that.titulo,_that.cuerpo,_that.leidaEn,_that.creadoEn);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Notificacion extends Notificacion {
  const _Notificacion({required this.id, required this.distribuidorId, required this.perfilId, this.pedidoId, required this.titulo, this.cuerpo = '', this.leidaEn, required this.creadoEn}): super._();
  factory _Notificacion.fromJson(Map<String, dynamic> json) => _$NotificacionFromJson(json);

@override final  String id;
@override final  String distribuidorId;
@override final  String perfilId;
/// Pedido del que habla, si habla de uno.
@override final  String? pedidoId;
@override final  String titulo;
@override@JsonKey() final  String cuerpo;
@override final  DateTime? leidaEn;
@override final  DateTime creadoEn;

/// Create a copy of Notificacion
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$NotificacionCopyWith<_Notificacion> get copyWith => __$NotificacionCopyWithImpl<_Notificacion>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$NotificacionToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Notificacion&&(identical(other.id, id) || other.id == id)&&(identical(other.distribuidorId, distribuidorId) || other.distribuidorId == distribuidorId)&&(identical(other.perfilId, perfilId) || other.perfilId == perfilId)&&(identical(other.pedidoId, pedidoId) || other.pedidoId == pedidoId)&&(identical(other.titulo, titulo) || other.titulo == titulo)&&(identical(other.cuerpo, cuerpo) || other.cuerpo == cuerpo)&&(identical(other.leidaEn, leidaEn) || other.leidaEn == leidaEn)&&(identical(other.creadoEn, creadoEn) || other.creadoEn == creadoEn));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,distribuidorId,perfilId,pedidoId,titulo,cuerpo,leidaEn,creadoEn);
}

@override
String toString() {
    return 'Notificacion(id: $id, distribuidorId: $distribuidorId, perfilId: $perfilId, pedidoId: $pedidoId, titulo: $titulo, cuerpo: $cuerpo, leidaEn: $leidaEn, creadoEn: $creadoEn)';
}


}

/// @nodoc
abstract mixin class _$NotificacionCopyWith<$Res> implements $NotificacionCopyWith<$Res> {
  factory _$NotificacionCopyWith(_Notificacion value, $Res Function(_Notificacion) _then) = __$NotificacionCopyWithImpl;
@override @useResult
$Res call({
 String id, String distribuidorId, String perfilId, String? pedidoId, String titulo, String cuerpo, DateTime? leidaEn, DateTime creadoEn
});




}
/// @nodoc
class __$NotificacionCopyWithImpl<$Res>
    implements _$NotificacionCopyWith<$Res> {
  __$NotificacionCopyWithImpl(this._self, this._then);

  final _Notificacion _self;
  final $Res Function(_Notificacion) _then;

/// Create a copy of Notificacion
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? distribuidorId = null,Object? perfilId = null,Object? pedidoId = freezed,Object? titulo = null,Object? cuerpo = null,Object? leidaEn = freezed,Object? creadoEn = null,}) {
  return _then(_Notificacion(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,distribuidorId: null == distribuidorId ? _self.distribuidorId : distribuidorId // ignore: cast_nullable_to_non_nullable
as String,perfilId: null == perfilId ? _self.perfilId : perfilId // ignore: cast_nullable_to_non_nullable
as String,pedidoId: freezed == pedidoId ? _self.pedidoId : pedidoId // ignore: cast_nullable_to_non_nullable
as String?,titulo: null == titulo ? _self.titulo : titulo // ignore: cast_nullable_to_non_nullable
as String,cuerpo: null == cuerpo ? _self.cuerpo : cuerpo // ignore: cast_nullable_to_non_nullable
as String,leidaEn: freezed == leidaEn ? _self.leidaEn : leidaEn // ignore: cast_nullable_to_non_nullable
as DateTime?,creadoEn: null == creadoEn ? _self.creadoEn : creadoEn // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
