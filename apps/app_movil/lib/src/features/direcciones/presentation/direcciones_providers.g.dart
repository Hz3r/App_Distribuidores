// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'direcciones_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Repositorio inyectable; las pruebas lo reemplazan con un doble.

@ProviderFor(direccionesRepositorio)
final direccionesRepositorioProvider = DireccionesRepositorioProvider._();

/// Repositorio inyectable; las pruebas lo reemplazan con un doble.

final class DireccionesRepositorioProvider
    extends
        $FunctionalProvider<
          DireccionesRepositorio,
          DireccionesRepositorio,
          DireccionesRepositorio
        >
    with $Provider<DireccionesRepositorio> {
  /// Repositorio inyectable; las pruebas lo reemplazan con un doble.
  DireccionesRepositorioProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'direccionesRepositorioProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$direccionesRepositorioHash();

  @$internal
  @override
  $ProviderElement<DireccionesRepositorio> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DireccionesRepositorio create(Ref ref) {
    return direccionesRepositorio(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DireccionesRepositorio value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DireccionesRepositorio>(value),
    );
  }
}

String _$direccionesRepositorioHash() =>
    r'2bf08fde49635c0dedc1f363596fab9932aaa029';

/// Direcciones de entrega adicionales de la bodega activa. Se vuelven a leer
/// al cambiar de distribuidor o de bodega y al invalidarlo. Sin una
/// membresía de bodega activa falla con [StateError]. Sin reintentos
/// automáticos.

@ProviderFor(direccionesEntrega)
final direccionesEntregaProvider = DireccionesEntregaProvider._();

/// Direcciones de entrega adicionales de la bodega activa. Se vuelven a leer
/// al cambiar de distribuidor o de bodega y al invalidarlo. Sin una
/// membresía de bodega activa falla con [StateError]. Sin reintentos
/// automáticos.

final class DireccionesEntregaProvider
    extends
        $FunctionalProvider<
          AsyncValue<DireccionesDeLaBodega>,
          DireccionesDeLaBodega,
          FutureOr<DireccionesDeLaBodega>
        >
    with
        $FutureModifier<DireccionesDeLaBodega>,
        $FutureProvider<DireccionesDeLaBodega> {
  /// Direcciones de entrega adicionales de la bodega activa. Se vuelven a leer
  /// al cambiar de distribuidor o de bodega y al invalidarlo. Sin una
  /// membresía de bodega activa falla con [StateError]. Sin reintentos
  /// automáticos.
  DireccionesEntregaProvider._()
    : super(
        from: null,
        argument: null,
        retry: sinReintentos,
        name: r'direccionesEntregaProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$direccionesEntregaHash();

  @$internal
  @override
  $FutureProviderElement<DireccionesDeLaBodega> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<DireccionesDeLaBodega> create(Ref ref) {
    return direccionesEntrega(ref);
  }
}

String _$direccionesEntregaHash() =>
    r'47d109d3aa04bbf9d168cf61cdb28a2bf466cff0';
