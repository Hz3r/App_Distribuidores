// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'perfil_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Repositorio inyectable; las pruebas lo reemplazan con un doble.
///
/// Es el único lugar de `presentation` del perfil que construye la
/// implementación de `data`.

@ProviderFor(perfilRepositorio)
final perfilRepositorioProvider = PerfilRepositorioProvider._();

/// Repositorio inyectable; las pruebas lo reemplazan con un doble.
///
/// Es el único lugar de `presentation` del perfil que construye la
/// implementación de `data`.

final class PerfilRepositorioProvider
    extends
        $FunctionalProvider<
          PerfilRepositorio,
          PerfilRepositorio,
          PerfilRepositorio
        >
    with $Provider<PerfilRepositorio> {
  /// Repositorio inyectable; las pruebas lo reemplazan con un doble.
  ///
  /// Es el único lugar de `presentation` del perfil que construye la
  /// implementación de `data`.
  PerfilRepositorioProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'perfilRepositorioProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$perfilRepositorioHash();

  @$internal
  @override
  $ProviderElement<PerfilRepositorio> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PerfilRepositorio create(Ref ref) {
    return perfilRepositorio(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PerfilRepositorio value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PerfilRepositorio>(value),
    );
  }
}

String _$perfilRepositorioHash() => r'797a11a51ab0a1778935837a8854d365e06c8c04';

/// Abre un enlace (`tel:` o WhatsApp) fuera de la app; `false` si no se
/// pudo. Las pruebas lo reemplazan para no lanzar nada.

@ProviderFor(abrirEnlace)
final abrirEnlaceProvider = AbrirEnlaceProvider._();

/// Abre un enlace (`tel:` o WhatsApp) fuera de la app; `false` si no se
/// pudo. Las pruebas lo reemplazan para no lanzar nada.

final class AbrirEnlaceProvider
    extends
        $FunctionalProvider<
          Future<bool> Function(Uri),
          Future<bool> Function(Uri),
          Future<bool> Function(Uri)
        >
    with $Provider<Future<bool> Function(Uri)> {
  /// Abre un enlace (`tel:` o WhatsApp) fuera de la app; `false` si no se
  /// pudo. Las pruebas lo reemplazan para no lanzar nada.
  AbrirEnlaceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'abrirEnlaceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$abrirEnlaceHash();

  @$internal
  @override
  $ProviderElement<Future<bool> Function(Uri)> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Future<bool> Function(Uri) create(Ref ref) {
    return abrirEnlace(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Future<bool> Function(Uri) value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Future<bool> Function(Uri)>(value),
    );
  }
}

String _$abrirEnlaceHash() => r'c79756048ebceee2f596bbd296e0f5c6c458aa20';

/// Pedidos no cancelados y lo comprado en el año en curso (en la zona del
/// distribuidor) por la bodega activa. Se vuelve a leer al cambiar de
/// distribuidor o de bodega y al invalidarlo ([invalidarTrasPedido]). Sin una
/// membresía de bodega activa falla con [StateError]. Sin reintentos
/// automáticos.

@ProviderFor(cifrasAnio)
final cifrasAnioProvider = CifrasAnioProvider._();

/// Pedidos no cancelados y lo comprado en el año en curso (en la zona del
/// distribuidor) por la bodega activa. Se vuelve a leer al cambiar de
/// distribuidor o de bodega y al invalidarlo ([invalidarTrasPedido]). Sin una
/// membresía de bodega activa falla con [StateError]. Sin reintentos
/// automáticos.

final class CifrasAnioProvider
    extends
        $FunctionalProvider<
          AsyncValue<CifrasDelAnio>,
          CifrasDelAnio,
          FutureOr<CifrasDelAnio>
        >
    with $FutureModifier<CifrasDelAnio>, $FutureProvider<CifrasDelAnio> {
  /// Pedidos no cancelados y lo comprado en el año en curso (en la zona del
  /// distribuidor) por la bodega activa. Se vuelve a leer al cambiar de
  /// distribuidor o de bodega y al invalidarlo ([invalidarTrasPedido]). Sin una
  /// membresía de bodega activa falla con [StateError]. Sin reintentos
  /// automáticos.
  CifrasAnioProvider._()
    : super(
        from: null,
        argument: null,
        retry: sinReintentos,
        name: r'cifrasAnioProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cifrasAnioHash();

  @$internal
  @override
  $FutureProviderElement<CifrasDelAnio> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<CifrasDelAnio> create(Ref ref) {
    return cifrasAnio(ref);
  }
}

String _$cifrasAnioHash() => r'8887c3691c008c7d29dc26cf42354d4b2094029d';

/// El perfil de la persona con sesión (su nombre). Se vuelve a leer al
/// cambiar de cuenta; `ref.invalidate(miPerfilProvider)` lo refresca. Sin
/// reintentos automáticos.

@ProviderFor(miPerfil)
final miPerfilProvider = MiPerfilProvider._();

/// El perfil de la persona con sesión (su nombre). Se vuelve a leer al
/// cambiar de cuenta; `ref.invalidate(miPerfilProvider)` lo refresca. Sin
/// reintentos automáticos.

final class MiPerfilProvider
    extends $FunctionalProvider<AsyncValue<Perfil?>, Perfil?, FutureOr<Perfil?>>
    with $FutureModifier<Perfil?>, $FutureProvider<Perfil?> {
  /// El perfil de la persona con sesión (su nombre). Se vuelve a leer al
  /// cambiar de cuenta; `ref.invalidate(miPerfilProvider)` lo refresca. Sin
  /// reintentos automáticos.
  MiPerfilProvider._()
    : super(
        from: null,
        argument: null,
        retry: sinReintentos,
        name: r'miPerfilProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$miPerfilHash();

  @$internal
  @override
  $FutureProviderElement<Perfil?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Perfil?> create(Ref ref) {
    return miPerfil(ref);
  }
}

String _$miPerfilHash() => r'd1845d639db5f885603f191f0bc7443174f3ceb0';

/// Cambia o quita la foto de perfil de la persona. [state] es `true`
/// mientras hay un cambio en curso; otro se ignora.

@ProviderFor(FotoPerfil)
final fotoPerfilProvider = FotoPerfilProvider._();

/// Cambia o quita la foto de perfil de la persona. [state] es `true`
/// mientras hay un cambio en curso; otro se ignora.
final class FotoPerfilProvider extends $NotifierProvider<FotoPerfil, bool> {
  /// Cambia o quita la foto de perfil de la persona. [state] es `true`
  /// mientras hay un cambio en curso; otro se ignora.
  FotoPerfilProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'fotoPerfilProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$fotoPerfilHash();

  @$internal
  @override
  FotoPerfil create() => FotoPerfil();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$fotoPerfilHash() => r'ed055ff0cfe975214aa94b09007d4c083eff6a5e';

/// Cambia o quita la foto de perfil de la persona. [state] es `true`
/// mientras hay un cambio en curso; otro se ignora.

abstract class _$FotoPerfil extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
