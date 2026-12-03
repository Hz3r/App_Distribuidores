// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'usuarios_negocio_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Repositorio inyectable; las pruebas lo reemplazan con un doble.

@ProviderFor(usuariosNegocioRepositorio)
final usuariosNegocioRepositorioProvider =
    UsuariosNegocioRepositorioProvider._();

/// Repositorio inyectable; las pruebas lo reemplazan con un doble.

final class UsuariosNegocioRepositorioProvider
    extends
        $FunctionalProvider<
          UsuariosNegocioRepositorio,
          UsuariosNegocioRepositorio,
          UsuariosNegocioRepositorio
        >
    with $Provider<UsuariosNegocioRepositorio> {
  /// Repositorio inyectable; las pruebas lo reemplazan con un doble.
  UsuariosNegocioRepositorioProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'usuariosNegocioRepositorioProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$usuariosNegocioRepositorioHash();

  @$internal
  @override
  $ProviderElement<UsuariosNegocioRepositorio> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  UsuariosNegocioRepositorio create(Ref ref) {
    return usuariosNegocioRepositorio(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UsuariosNegocioRepositorio value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UsuariosNegocioRepositorio>(value),
    );
  }
}

String _$usuariosNegocioRepositorioHash() =>
    r'623e4315eafc687df385d52d765d29e242eb499a';

/// Las personas que entran a nombre de la bodega activa. Se vuelve a leer al
/// cambiar de distribuidor o de bodega y al invalidarlo. Sin una membresía
/// de bodega activa falla con [StateError]. Sin reintentos automáticos.

@ProviderFor(usuariosNegocio)
final usuariosNegocioProvider = UsuariosNegocioProvider._();

/// Las personas que entran a nombre de la bodega activa. Se vuelve a leer al
/// cambiar de distribuidor o de bodega y al invalidarlo. Sin una membresía
/// de bodega activa falla con [StateError]. Sin reintentos automáticos.

final class UsuariosNegocioProvider
    extends
        $FunctionalProvider<
          AsyncValue<UsuariosDeLaBodega>,
          UsuariosDeLaBodega,
          FutureOr<UsuariosDeLaBodega>
        >
    with
        $FutureModifier<UsuariosDeLaBodega>,
        $FutureProvider<UsuariosDeLaBodega> {
  /// Las personas que entran a nombre de la bodega activa. Se vuelve a leer al
  /// cambiar de distribuidor o de bodega y al invalidarlo. Sin una membresía
  /// de bodega activa falla con [StateError]. Sin reintentos automáticos.
  UsuariosNegocioProvider._()
    : super(
        from: null,
        argument: null,
        retry: sinReintentos,
        name: r'usuariosNegocioProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$usuariosNegocioHash();

  @$internal
  @override
  $FutureProviderElement<UsuariosDeLaBodega> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<UsuariosDeLaBodega> create(Ref ref) {
    return usuariosNegocio(ref);
  }
}

String _$usuariosNegocioHash() => r'599906f0132ded66564dd0ca80501794a02a44f8';
