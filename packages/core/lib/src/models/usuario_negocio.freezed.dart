// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'usuario_negocio.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$UsuarioNegocio {

 String get perfilId; String get nombre; String? get telefono;/// Ruta de su foto en el bucket `avatares`.
 String? get avatarRuta; EstadoMembresia get estado;/// Desde cuándo tiene acceso a la bodega.
 DateTime get desde;
/// Create a copy of UsuarioNegocio
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UsuarioNegocioCopyWith<UsuarioNegocio> get copyWith => _$UsuarioNegocioCopyWithImpl<UsuarioNegocio>(this as UsuarioNegocio, _$identity);

  /// Serializes this UsuarioNegocio to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as UsuarioNegocio;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UsuarioNegocio&&(identical(other.perfilId, _this.perfilId) || other.perfilId == _this.perfilId)&&(identical(other.nombre, _this.nombre) || other.nombre == _this.nombre)&&(identical(other.telefono, _this.telefono) || other.telefono == _this.telefono)&&(identical(other.avatarRuta, _this.avatarRuta) || other.avatarRuta == _this.avatarRuta)&&(identical(other.estado, _this.estado) || other.estado == _this.estado)&&(identical(other.desde, _this.desde) || other.desde == _this.desde));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as UsuarioNegocio;
  return Object.hash(runtimeType,_this.perfilId,_this.nombre,_this.telefono,_this.avatarRuta,_this.estado,_this.desde);
}

@override
String toString() {
  final _this = this as UsuarioNegocio;
  return 'UsuarioNegocio(perfilId: ${_this.perfilId}, nombre: ${_this.nombre}, telefono: ${_this.telefono}, avatarRuta: ${_this.avatarRuta}, estado: ${_this.estado}, desde: ${_this.desde})';
}


}

/// @nodoc
abstract mixin class $UsuarioNegocioCopyWith<$Res>  {
  factory $UsuarioNegocioCopyWith(UsuarioNegocio value, $Res Function(UsuarioNegocio) _then) = _$UsuarioNegocioCopyWithImpl;
@useResult
$Res call({
 String perfilId, String nombre, String? telefono, String? avatarRuta, EstadoMembresia estado, DateTime desde
});




}
/// @nodoc
class _$UsuarioNegocioCopyWithImpl<$Res>
    implements $UsuarioNegocioCopyWith<$Res> {
  _$UsuarioNegocioCopyWithImpl(this._self, this._then);

  final UsuarioNegocio _self;
  final $Res Function(UsuarioNegocio) _then;

/// Create a copy of UsuarioNegocio
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? perfilId = null,Object? nombre = null,Object? telefono = freezed,Object? avatarRuta = freezed,Object? estado = null,Object? desde = null,}) {
  return _then(UsuarioNegocio(
perfilId: null == perfilId ? _self.perfilId : perfilId // ignore: cast_nullable_to_non_nullable
as String,nombre: null == nombre ? _self.nombre : nombre // ignore: cast_nullable_to_non_nullable
as String,telefono: freezed == telefono ? _self.telefono : telefono // ignore: cast_nullable_to_non_nullable
as String?,avatarRuta: freezed == avatarRuta ? _self.avatarRuta : avatarRuta // ignore: cast_nullable_to_non_nullable
as String?,estado: null == estado ? _self.estado : estado // ignore: cast_nullable_to_non_nullable
as EstadoMembresia,desde: null == desde ? _self.desde : desde // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [UsuarioNegocio].
extension UsuarioNegocioPatterns on UsuarioNegocio {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UsuarioNegocio value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UsuarioNegocio() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UsuarioNegocio value)  $default,){
final _that = this;
switch (_that) {
case _UsuarioNegocio():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UsuarioNegocio value)?  $default,){
final _that = this;
switch (_that) {
case _UsuarioNegocio() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String perfilId,  String nombre,  String? telefono,  String? avatarRuta,  EstadoMembresia estado,  DateTime desde)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UsuarioNegocio() when $default != null:
return $default(_that.perfilId,_that.nombre,_that.telefono,_that.avatarRuta,_that.estado,_that.desde);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String perfilId,  String nombre,  String? telefono,  String? avatarRuta,  EstadoMembresia estado,  DateTime desde)  $default,) {final _that = this;
switch (_that) {
case _UsuarioNegocio():
return $default(_that.perfilId,_that.nombre,_that.telefono,_that.avatarRuta,_that.estado,_that.desde);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String perfilId,  String nombre,  String? telefono,  String? avatarRuta,  EstadoMembresia estado,  DateTime desde)?  $default,) {final _that = this;
switch (_that) {
case _UsuarioNegocio() when $default != null:
return $default(_that.perfilId,_that.nombre,_that.telefono,_that.avatarRuta,_that.estado,_that.desde);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _UsuarioNegocio implements UsuarioNegocio {
  const _UsuarioNegocio({required this.perfilId, required this.nombre, this.telefono, this.avatarRuta, required this.estado, required this.desde});
  factory _UsuarioNegocio.fromJson(Map<String, dynamic> json) => _$UsuarioNegocioFromJson(json);

@override final  String perfilId;
@override final  String nombre;
@override final  String? telefono;
/// Ruta de su foto en el bucket `avatares`.
@override final  String? avatarRuta;
@override final  EstadoMembresia estado;
/// Desde cuándo tiene acceso a la bodega.
@override final  DateTime desde;

/// Create a copy of UsuarioNegocio
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UsuarioNegocioCopyWith<_UsuarioNegocio> get copyWith => __$UsuarioNegocioCopyWithImpl<_UsuarioNegocio>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$UsuarioNegocioToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _UsuarioNegocio&&(identical(other.perfilId, perfilId) || other.perfilId == perfilId)&&(identical(other.nombre, nombre) || other.nombre == nombre)&&(identical(other.telefono, telefono) || other.telefono == telefono)&&(identical(other.avatarRuta, avatarRuta) || other.avatarRuta == avatarRuta)&&(identical(other.estado, estado) || other.estado == estado)&&(identical(other.desde, desde) || other.desde == desde));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,perfilId,nombre,telefono,avatarRuta,estado,desde);
}

@override
String toString() {
    return 'UsuarioNegocio(perfilId: $perfilId, nombre: $nombre, telefono: $telefono, avatarRuta: $avatarRuta, estado: $estado, desde: $desde)';
}


}

/// @nodoc
abstract mixin class _$UsuarioNegocioCopyWith<$Res> implements $UsuarioNegocioCopyWith<$Res> {
  factory _$UsuarioNegocioCopyWith(_UsuarioNegocio value, $Res Function(_UsuarioNegocio) _then) = __$UsuarioNegocioCopyWithImpl;
@override @useResult
$Res call({
 String perfilId, String nombre, String? telefono, String? avatarRuta, EstadoMembresia estado, DateTime desde
});




}
/// @nodoc
class __$UsuarioNegocioCopyWithImpl<$Res>
    implements _$UsuarioNegocioCopyWith<$Res> {
  __$UsuarioNegocioCopyWithImpl(this._self, this._then);

  final _UsuarioNegocio _self;
  final $Res Function(_UsuarioNegocio) _then;

/// Create a copy of UsuarioNegocio
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? perfilId = null,Object? nombre = null,Object? telefono = freezed,Object? avatarRuta = freezed,Object? estado = null,Object? desde = null,}) {
  return _then(_UsuarioNegocio(
perfilId: null == perfilId ? _self.perfilId : perfilId // ignore: cast_nullable_to_non_nullable
as String,nombre: null == nombre ? _self.nombre : nombre // ignore: cast_nullable_to_non_nullable
as String,telefono: freezed == telefono ? _self.telefono : telefono // ignore: cast_nullable_to_non_nullable
as String?,avatarRuta: freezed == avatarRuta ? _self.avatarRuta : avatarRuta // ignore: cast_nullable_to_non_nullable
as String?,estado: null == estado ? _self.estado : estado // ignore: cast_nullable_to_non_nullable
as EstadoMembresia,desde: null == desde ? _self.desde : desde // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
