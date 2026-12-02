// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'direccion_entrega.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$DireccionEntrega {

 String get id; String get distribuidorId; String get clienteNegocioId;/// Nombre corto para reconocerla: "Almacén", "Local 2".
 String get etiqueta; String get direccion; String? get referencia; DateTime get creadoEn;
/// Create a copy of DireccionEntrega
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DireccionEntregaCopyWith<DireccionEntrega> get copyWith => _$DireccionEntregaCopyWithImpl<DireccionEntrega>(this as DireccionEntrega, _$identity);

  /// Serializes this DireccionEntrega to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as DireccionEntrega;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DireccionEntrega&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.distribuidorId, _this.distribuidorId) || other.distribuidorId == _this.distribuidorId)&&(identical(other.clienteNegocioId, _this.clienteNegocioId) || other.clienteNegocioId == _this.clienteNegocioId)&&(identical(other.etiqueta, _this.etiqueta) || other.etiqueta == _this.etiqueta)&&(identical(other.direccion, _this.direccion) || other.direccion == _this.direccion)&&(identical(other.referencia, _this.referencia) || other.referencia == _this.referencia)&&(identical(other.creadoEn, _this.creadoEn) || other.creadoEn == _this.creadoEn));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as DireccionEntrega;
  return Object.hash(runtimeType,_this.id,_this.distribuidorId,_this.clienteNegocioId,_this.etiqueta,_this.direccion,_this.referencia,_this.creadoEn);
}

@override
String toString() {
  final _this = this as DireccionEntrega;
  return 'DireccionEntrega(id: ${_this.id}, distribuidorId: ${_this.distribuidorId}, clienteNegocioId: ${_this.clienteNegocioId}, etiqueta: ${_this.etiqueta}, direccion: ${_this.direccion}, referencia: ${_this.referencia}, creadoEn: ${_this.creadoEn})';
}


}

/// @nodoc
abstract mixin class $DireccionEntregaCopyWith<$Res>  {
  factory $DireccionEntregaCopyWith(DireccionEntrega value, $Res Function(DireccionEntrega) _then) = _$DireccionEntregaCopyWithImpl;
@useResult
$Res call({
 String id, String distribuidorId, String clienteNegocioId, String etiqueta, String direccion, String? referencia, DateTime creadoEn
});




}
/// @nodoc
class _$DireccionEntregaCopyWithImpl<$Res>
    implements $DireccionEntregaCopyWith<$Res> {
  _$DireccionEntregaCopyWithImpl(this._self, this._then);

  final DireccionEntrega _self;
  final $Res Function(DireccionEntrega) _then;

/// Create a copy of DireccionEntrega
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? distribuidorId = null,Object? clienteNegocioId = null,Object? etiqueta = null,Object? direccion = null,Object? referencia = freezed,Object? creadoEn = null,}) {
  return _then(DireccionEntrega(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,distribuidorId: null == distribuidorId ? _self.distribuidorId : distribuidorId // ignore: cast_nullable_to_non_nullable
as String,clienteNegocioId: null == clienteNegocioId ? _self.clienteNegocioId : clienteNegocioId // ignore: cast_nullable_to_non_nullable
as String,etiqueta: null == etiqueta ? _self.etiqueta : etiqueta // ignore: cast_nullable_to_non_nullable
as String,direccion: null == direccion ? _self.direccion : direccion // ignore: cast_nullable_to_non_nullable
as String,referencia: freezed == referencia ? _self.referencia : referencia // ignore: cast_nullable_to_non_nullable
as String?,creadoEn: null == creadoEn ? _self.creadoEn : creadoEn // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [DireccionEntrega].
extension DireccionEntregaPatterns on DireccionEntrega {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DireccionEntrega value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DireccionEntrega() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DireccionEntrega value)  $default,){
final _that = this;
switch (_that) {
case _DireccionEntrega():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DireccionEntrega value)?  $default,){
final _that = this;
switch (_that) {
case _DireccionEntrega() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String distribuidorId,  String clienteNegocioId,  String etiqueta,  String direccion,  String? referencia,  DateTime creadoEn)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DireccionEntrega() when $default != null:
return $default(_that.id,_that.distribuidorId,_that.clienteNegocioId,_that.etiqueta,_that.direccion,_that.referencia,_that.creadoEn);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String distribuidorId,  String clienteNegocioId,  String etiqueta,  String direccion,  String? referencia,  DateTime creadoEn)  $default,) {final _that = this;
switch (_that) {
case _DireccionEntrega():
return $default(_that.id,_that.distribuidorId,_that.clienteNegocioId,_that.etiqueta,_that.direccion,_that.referencia,_that.creadoEn);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String distribuidorId,  String clienteNegocioId,  String etiqueta,  String direccion,  String? referencia,  DateTime creadoEn)?  $default,) {final _that = this;
switch (_that) {
case _DireccionEntrega() when $default != null:
return $default(_that.id,_that.distribuidorId,_that.clienteNegocioId,_that.etiqueta,_that.direccion,_that.referencia,_that.creadoEn);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DireccionEntrega implements DireccionEntrega {
  const _DireccionEntrega({required this.id, required this.distribuidorId, required this.clienteNegocioId, required this.etiqueta, required this.direccion, this.referencia, required this.creadoEn});
  factory _DireccionEntrega.fromJson(Map<String, dynamic> json) => _$DireccionEntregaFromJson(json);

@override final  String id;
@override final  String distribuidorId;
@override final  String clienteNegocioId;
/// Nombre corto para reconocerla: "Almacén", "Local 2".
@override final  String etiqueta;
@override final  String direccion;
@override final  String? referencia;
@override final  DateTime creadoEn;

/// Create a copy of DireccionEntrega
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DireccionEntregaCopyWith<_DireccionEntrega> get copyWith => __$DireccionEntregaCopyWithImpl<_DireccionEntrega>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DireccionEntregaToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DireccionEntrega&&(identical(other.id, id) || other.id == id)&&(identical(other.distribuidorId, distribuidorId) || other.distribuidorId == distribuidorId)&&(identical(other.clienteNegocioId, clienteNegocioId) || other.clienteNegocioId == clienteNegocioId)&&(identical(other.etiqueta, etiqueta) || other.etiqueta == etiqueta)&&(identical(other.direccion, direccion) || other.direccion == direccion)&&(identical(other.referencia, referencia) || other.referencia == referencia)&&(identical(other.creadoEn, creadoEn) || other.creadoEn == creadoEn));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,distribuidorId,clienteNegocioId,etiqueta,direccion,referencia,creadoEn);
}

@override
String toString() {
    return 'DireccionEntrega(id: $id, distribuidorId: $distribuidorId, clienteNegocioId: $clienteNegocioId, etiqueta: $etiqueta, direccion: $direccion, referencia: $referencia, creadoEn: $creadoEn)';
}


}

/// @nodoc
abstract mixin class _$DireccionEntregaCopyWith<$Res> implements $DireccionEntregaCopyWith<$Res> {
  factory _$DireccionEntregaCopyWith(_DireccionEntrega value, $Res Function(_DireccionEntrega) _then) = __$DireccionEntregaCopyWithImpl;
@override @useResult
$Res call({
 String id, String distribuidorId, String clienteNegocioId, String etiqueta, String direccion, String? referencia, DateTime creadoEn
});




}
/// @nodoc
class __$DireccionEntregaCopyWithImpl<$Res>
    implements _$DireccionEntregaCopyWith<$Res> {
  __$DireccionEntregaCopyWithImpl(this._self, this._then);

  final _DireccionEntrega _self;
  final $Res Function(_DireccionEntrega) _then;

/// Create a copy of DireccionEntrega
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? distribuidorId = null,Object? clienteNegocioId = null,Object? etiqueta = null,Object? direccion = null,Object? referencia = freezed,Object? creadoEn = null,}) {
  return _then(_DireccionEntrega(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,distribuidorId: null == distribuidorId ? _self.distribuidorId : distribuidorId // ignore: cast_nullable_to_non_nullable
as String,clienteNegocioId: null == clienteNegocioId ? _self.clienteNegocioId : clienteNegocioId // ignore: cast_nullable_to_non_nullable
as String,etiqueta: null == etiqueta ? _self.etiqueta : etiqueta // ignore: cast_nullable_to_non_nullable
as String,direccion: null == direccion ? _self.direccion : direccion // ignore: cast_nullable_to_non_nullable
as String,referencia: freezed == referencia ? _self.referencia : referencia // ignore: cast_nullable_to_non_nullable
as String?,creadoEn: null == creadoEn ? _self.creadoEn : creadoEn // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
