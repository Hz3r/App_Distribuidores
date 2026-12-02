// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'comprobante_pago.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ComprobantePago {

 String get id; String get distribuidorId; String get pedidoId; String get clienteId; int get montoCentimos; MetodoPago get metodo; String? get numeroOperacion;/// Ruta de la foto en el bucket privado `comprobantes`. Se muestra con
/// una URL firmada.
 String get imagenRuta; EstadoComprobante get estado; String? get motivoRechazo; String? get pagoId; String? get enviadoPor; String? get revisadoPor; DateTime? get revisadoEn; DateTime get creadoEn;
/// Create a copy of ComprobantePago
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ComprobantePagoCopyWith<ComprobantePago> get copyWith => _$ComprobantePagoCopyWithImpl<ComprobantePago>(this as ComprobantePago, _$identity);

  /// Serializes this ComprobantePago to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ComprobantePago;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ComprobantePago&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.distribuidorId, _this.distribuidorId) || other.distribuidorId == _this.distribuidorId)&&(identical(other.pedidoId, _this.pedidoId) || other.pedidoId == _this.pedidoId)&&(identical(other.clienteId, _this.clienteId) || other.clienteId == _this.clienteId)&&(identical(other.montoCentimos, _this.montoCentimos) || other.montoCentimos == _this.montoCentimos)&&(identical(other.metodo, _this.metodo) || other.metodo == _this.metodo)&&(identical(other.numeroOperacion, _this.numeroOperacion) || other.numeroOperacion == _this.numeroOperacion)&&(identical(other.imagenRuta, _this.imagenRuta) || other.imagenRuta == _this.imagenRuta)&&(identical(other.estado, _this.estado) || other.estado == _this.estado)&&(identical(other.motivoRechazo, _this.motivoRechazo) || other.motivoRechazo == _this.motivoRechazo)&&(identical(other.pagoId, _this.pagoId) || other.pagoId == _this.pagoId)&&(identical(other.enviadoPor, _this.enviadoPor) || other.enviadoPor == _this.enviadoPor)&&(identical(other.revisadoPor, _this.revisadoPor) || other.revisadoPor == _this.revisadoPor)&&(identical(other.revisadoEn, _this.revisadoEn) || other.revisadoEn == _this.revisadoEn)&&(identical(other.creadoEn, _this.creadoEn) || other.creadoEn == _this.creadoEn));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ComprobantePago;
  return Object.hash(runtimeType,_this.id,_this.distribuidorId,_this.pedidoId,_this.clienteId,_this.montoCentimos,_this.metodo,_this.numeroOperacion,_this.imagenRuta,_this.estado,_this.motivoRechazo,_this.pagoId,_this.enviadoPor,_this.revisadoPor,_this.revisadoEn,_this.creadoEn);
}

@override
String toString() {
  final _this = this as ComprobantePago;
  return 'ComprobantePago(id: ${_this.id}, distribuidorId: ${_this.distribuidorId}, pedidoId: ${_this.pedidoId}, clienteId: ${_this.clienteId}, montoCentimos: ${_this.montoCentimos}, metodo: ${_this.metodo}, numeroOperacion: ${_this.numeroOperacion}, imagenRuta: ${_this.imagenRuta}, estado: ${_this.estado}, motivoRechazo: ${_this.motivoRechazo}, pagoId: ${_this.pagoId}, enviadoPor: ${_this.enviadoPor}, revisadoPor: ${_this.revisadoPor}, revisadoEn: ${_this.revisadoEn}, creadoEn: ${_this.creadoEn})';
}


}

/// @nodoc
abstract mixin class $ComprobantePagoCopyWith<$Res>  {
  factory $ComprobantePagoCopyWith(ComprobantePago value, $Res Function(ComprobantePago) _then) = _$ComprobantePagoCopyWithImpl;
@useResult
$Res call({
 String id, String distribuidorId, String pedidoId, String clienteId, int montoCentimos, MetodoPago metodo, String? numeroOperacion, String imagenRuta, EstadoComprobante estado, String? motivoRechazo, String? pagoId, String? enviadoPor, String? revisadoPor, DateTime? revisadoEn, DateTime creadoEn
});




}
/// @nodoc
class _$ComprobantePagoCopyWithImpl<$Res>
    implements $ComprobantePagoCopyWith<$Res> {
  _$ComprobantePagoCopyWithImpl(this._self, this._then);

  final ComprobantePago _self;
  final $Res Function(ComprobantePago) _then;

/// Create a copy of ComprobantePago
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? distribuidorId = null,Object? pedidoId = null,Object? clienteId = null,Object? montoCentimos = null,Object? metodo = null,Object? numeroOperacion = freezed,Object? imagenRuta = null,Object? estado = null,Object? motivoRechazo = freezed,Object? pagoId = freezed,Object? enviadoPor = freezed,Object? revisadoPor = freezed,Object? revisadoEn = freezed,Object? creadoEn = null,}) {
  return _then(ComprobantePago(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,distribuidorId: null == distribuidorId ? _self.distribuidorId : distribuidorId // ignore: cast_nullable_to_non_nullable
as String,pedidoId: null == pedidoId ? _self.pedidoId : pedidoId // ignore: cast_nullable_to_non_nullable
as String,clienteId: null == clienteId ? _self.clienteId : clienteId // ignore: cast_nullable_to_non_nullable
as String,montoCentimos: null == montoCentimos ? _self.montoCentimos : montoCentimos // ignore: cast_nullable_to_non_nullable
as int,metodo: null == metodo ? _self.metodo : metodo // ignore: cast_nullable_to_non_nullable
as MetodoPago,numeroOperacion: freezed == numeroOperacion ? _self.numeroOperacion : numeroOperacion // ignore: cast_nullable_to_non_nullable
as String?,imagenRuta: null == imagenRuta ? _self.imagenRuta : imagenRuta // ignore: cast_nullable_to_non_nullable
as String,estado: null == estado ? _self.estado : estado // ignore: cast_nullable_to_non_nullable
as EstadoComprobante,motivoRechazo: freezed == motivoRechazo ? _self.motivoRechazo : motivoRechazo // ignore: cast_nullable_to_non_nullable
as String?,pagoId: freezed == pagoId ? _self.pagoId : pagoId // ignore: cast_nullable_to_non_nullable
as String?,enviadoPor: freezed == enviadoPor ? _self.enviadoPor : enviadoPor // ignore: cast_nullable_to_non_nullable
as String?,revisadoPor: freezed == revisadoPor ? _self.revisadoPor : revisadoPor // ignore: cast_nullable_to_non_nullable
as String?,revisadoEn: freezed == revisadoEn ? _self.revisadoEn : revisadoEn // ignore: cast_nullable_to_non_nullable
as DateTime?,creadoEn: null == creadoEn ? _self.creadoEn : creadoEn // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [ComprobantePago].
extension ComprobantePagoPatterns on ComprobantePago {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ComprobantePago value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ComprobantePago() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ComprobantePago value)  $default,){
final _that = this;
switch (_that) {
case _ComprobantePago():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ComprobantePago value)?  $default,){
final _that = this;
switch (_that) {
case _ComprobantePago() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String distribuidorId,  String pedidoId,  String clienteId,  int montoCentimos,  MetodoPago metodo,  String? numeroOperacion,  String imagenRuta,  EstadoComprobante estado,  String? motivoRechazo,  String? pagoId,  String? enviadoPor,  String? revisadoPor,  DateTime? revisadoEn,  DateTime creadoEn)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ComprobantePago() when $default != null:
return $default(_that.id,_that.distribuidorId,_that.pedidoId,_that.clienteId,_that.montoCentimos,_that.metodo,_that.numeroOperacion,_that.imagenRuta,_that.estado,_that.motivoRechazo,_that.pagoId,_that.enviadoPor,_that.revisadoPor,_that.revisadoEn,_that.creadoEn);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String distribuidorId,  String pedidoId,  String clienteId,  int montoCentimos,  MetodoPago metodo,  String? numeroOperacion,  String imagenRuta,  EstadoComprobante estado,  String? motivoRechazo,  String? pagoId,  String? enviadoPor,  String? revisadoPor,  DateTime? revisadoEn,  DateTime creadoEn)  $default,) {final _that = this;
switch (_that) {
case _ComprobantePago():
return $default(_that.id,_that.distribuidorId,_that.pedidoId,_that.clienteId,_that.montoCentimos,_that.metodo,_that.numeroOperacion,_that.imagenRuta,_that.estado,_that.motivoRechazo,_that.pagoId,_that.enviadoPor,_that.revisadoPor,_that.revisadoEn,_that.creadoEn);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String distribuidorId,  String pedidoId,  String clienteId,  int montoCentimos,  MetodoPago metodo,  String? numeroOperacion,  String imagenRuta,  EstadoComprobante estado,  String? motivoRechazo,  String? pagoId,  String? enviadoPor,  String? revisadoPor,  DateTime? revisadoEn,  DateTime creadoEn)?  $default,) {final _that = this;
switch (_that) {
case _ComprobantePago() when $default != null:
return $default(_that.id,_that.distribuidorId,_that.pedidoId,_that.clienteId,_that.montoCentimos,_that.metodo,_that.numeroOperacion,_that.imagenRuta,_that.estado,_that.motivoRechazo,_that.pagoId,_that.enviadoPor,_that.revisadoPor,_that.revisadoEn,_that.creadoEn);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ComprobantePago implements ComprobantePago {
  const _ComprobantePago({required this.id, required this.distribuidorId, required this.pedidoId, required this.clienteId, required this.montoCentimos, required this.metodo, this.numeroOperacion, required this.imagenRuta, this.estado = EstadoComprobante.pendiente, this.motivoRechazo, this.pagoId, this.enviadoPor, this.revisadoPor, this.revisadoEn, required this.creadoEn});
  factory _ComprobantePago.fromJson(Map<String, dynamic> json) => _$ComprobantePagoFromJson(json);

@override final  String id;
@override final  String distribuidorId;
@override final  String pedidoId;
@override final  String clienteId;
@override final  int montoCentimos;
@override final  MetodoPago metodo;
@override final  String? numeroOperacion;
/// Ruta de la foto en el bucket privado `comprobantes`. Se muestra con
/// una URL firmada.
@override final  String imagenRuta;
@override@JsonKey() final  EstadoComprobante estado;
@override final  String? motivoRechazo;
@override final  String? pagoId;
@override final  String? enviadoPor;
@override final  String? revisadoPor;
@override final  DateTime? revisadoEn;
@override final  DateTime creadoEn;

/// Create a copy of ComprobantePago
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ComprobantePagoCopyWith<_ComprobantePago> get copyWith => __$ComprobantePagoCopyWithImpl<_ComprobantePago>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ComprobantePagoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ComprobantePago&&(identical(other.id, id) || other.id == id)&&(identical(other.distribuidorId, distribuidorId) || other.distribuidorId == distribuidorId)&&(identical(other.pedidoId, pedidoId) || other.pedidoId == pedidoId)&&(identical(other.clienteId, clienteId) || other.clienteId == clienteId)&&(identical(other.montoCentimos, montoCentimos) || other.montoCentimos == montoCentimos)&&(identical(other.metodo, metodo) || other.metodo == metodo)&&(identical(other.numeroOperacion, numeroOperacion) || other.numeroOperacion == numeroOperacion)&&(identical(other.imagenRuta, imagenRuta) || other.imagenRuta == imagenRuta)&&(identical(other.estado, estado) || other.estado == estado)&&(identical(other.motivoRechazo, motivoRechazo) || other.motivoRechazo == motivoRechazo)&&(identical(other.pagoId, pagoId) || other.pagoId == pagoId)&&(identical(other.enviadoPor, enviadoPor) || other.enviadoPor == enviadoPor)&&(identical(other.revisadoPor, revisadoPor) || other.revisadoPor == revisadoPor)&&(identical(other.revisadoEn, revisadoEn) || other.revisadoEn == revisadoEn)&&(identical(other.creadoEn, creadoEn) || other.creadoEn == creadoEn));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,distribuidorId,pedidoId,clienteId,montoCentimos,metodo,numeroOperacion,imagenRuta,estado,motivoRechazo,pagoId,enviadoPor,revisadoPor,revisadoEn,creadoEn);
}

@override
String toString() {
    return 'ComprobantePago(id: $id, distribuidorId: $distribuidorId, pedidoId: $pedidoId, clienteId: $clienteId, montoCentimos: $montoCentimos, metodo: $metodo, numeroOperacion: $numeroOperacion, imagenRuta: $imagenRuta, estado: $estado, motivoRechazo: $motivoRechazo, pagoId: $pagoId, enviadoPor: $enviadoPor, revisadoPor: $revisadoPor, revisadoEn: $revisadoEn, creadoEn: $creadoEn)';
}


}

/// @nodoc
abstract mixin class _$ComprobantePagoCopyWith<$Res> implements $ComprobantePagoCopyWith<$Res> {
  factory _$ComprobantePagoCopyWith(_ComprobantePago value, $Res Function(_ComprobantePago) _then) = __$ComprobantePagoCopyWithImpl;
@override @useResult
$Res call({
 String id, String distribuidorId, String pedidoId, String clienteId, int montoCentimos, MetodoPago metodo, String? numeroOperacion, String imagenRuta, EstadoComprobante estado, String? motivoRechazo, String? pagoId, String? enviadoPor, String? revisadoPor, DateTime? revisadoEn, DateTime creadoEn
});




}
/// @nodoc
class __$ComprobantePagoCopyWithImpl<$Res>
    implements _$ComprobantePagoCopyWith<$Res> {
  __$ComprobantePagoCopyWithImpl(this._self, this._then);

  final _ComprobantePago _self;
  final $Res Function(_ComprobantePago) _then;

/// Create a copy of ComprobantePago
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? distribuidorId = null,Object? pedidoId = null,Object? clienteId = null,Object? montoCentimos = null,Object? metodo = null,Object? numeroOperacion = freezed,Object? imagenRuta = null,Object? estado = null,Object? motivoRechazo = freezed,Object? pagoId = freezed,Object? enviadoPor = freezed,Object? revisadoPor = freezed,Object? revisadoEn = freezed,Object? creadoEn = null,}) {
  return _then(_ComprobantePago(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,distribuidorId: null == distribuidorId ? _self.distribuidorId : distribuidorId // ignore: cast_nullable_to_non_nullable
as String,pedidoId: null == pedidoId ? _self.pedidoId : pedidoId // ignore: cast_nullable_to_non_nullable
as String,clienteId: null == clienteId ? _self.clienteId : clienteId // ignore: cast_nullable_to_non_nullable
as String,montoCentimos: null == montoCentimos ? _self.montoCentimos : montoCentimos // ignore: cast_nullable_to_non_nullable
as int,metodo: null == metodo ? _self.metodo : metodo // ignore: cast_nullable_to_non_nullable
as MetodoPago,numeroOperacion: freezed == numeroOperacion ? _self.numeroOperacion : numeroOperacion // ignore: cast_nullable_to_non_nullable
as String?,imagenRuta: null == imagenRuta ? _self.imagenRuta : imagenRuta // ignore: cast_nullable_to_non_nullable
as String,estado: null == estado ? _self.estado : estado // ignore: cast_nullable_to_non_nullable
as EstadoComprobante,motivoRechazo: freezed == motivoRechazo ? _self.motivoRechazo : motivoRechazo // ignore: cast_nullable_to_non_nullable
as String?,pagoId: freezed == pagoId ? _self.pagoId : pagoId // ignore: cast_nullable_to_non_nullable
as String?,enviadoPor: freezed == enviadoPor ? _self.enviadoPor : enviadoPor // ignore: cast_nullable_to_non_nullable
as String?,revisadoPor: freezed == revisadoPor ? _self.revisadoPor : revisadoPor // ignore: cast_nullable_to_non_nullable
as String?,revisadoEn: freezed == revisadoEn ? _self.revisadoEn : revisadoEn // ignore: cast_nullable_to_non_nullable
as DateTime?,creadoEn: null == creadoEn ? _self.creadoEn : creadoEn // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
