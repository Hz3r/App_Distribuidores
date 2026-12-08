// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'zona_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Las pruebas lo reemplazan con uno sobre un repositorio doble.

@ProviderFor(membresiasLeidas)
final membresiasLeidasProvider = MembresiasLeidasProvider._();

/// Las pruebas lo reemplazan con uno sobre un repositorio doble.

final class MembresiasLeidasProvider
    extends
        $FunctionalProvider<
          MembresiasLeidas,
          MembresiasLeidas,
          MembresiasLeidas
        >
    with $Provider<MembresiasLeidas> {
  /// Las pruebas lo reemplazan con uno sobre un repositorio doble.
  MembresiasLeidasProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'membresiasLeidasProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$membresiasLeidasHash();

  @$internal
  @override
  $ProviderElement<MembresiasLeidas> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  MembresiasLeidas create(Ref ref) {
    return membresiasLeidas(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MembresiasLeidas value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MembresiasLeidas>(value),
    );
  }
}

String _$membresiasLeidasHash() => r'fd4ddb74f679b96803cb64bf7634a705519ce83b';

/// Quita este teléfono de los avisos de la bodega.

@ProviderFor(quitarPush)
final quitarPushProvider = QuitarPushProvider._();

/// Quita este teléfono de los avisos de la bodega.

final class QuitarPushProvider
    extends
        $FunctionalProvider<
          Future<void> Function(),
          Future<void> Function(),
          Future<void> Function()
        >
    with $Provider<Future<void> Function()> {
  /// Quita este teléfono de los avisos de la bodega.
  QuitarPushProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'quitarPushProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$quitarPushHash();

  @$internal
  @override
  $ProviderElement<Future<void> Function()> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Future<void> Function() create(Ref ref) {
    return quitarPush(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Future<void> Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Future<void> Function()>(value),
    );
  }
}

String _$quitarPushHash() => r'ff79720b13c9cc0d643970f72d0f3dc4daae45b2';

/// Lo que eligió una persona que tiene las dos zonas; `null` si aún no elige.
/// Se olvida al cerrar sesión: vale para esta entrada, no para la siguiente.

@ProviderFor(ZonaElegida)
final zonaElegidaProvider = ZonaElegidaProvider._();

/// Lo que eligió una persona que tiene las dos zonas; `null` si aún no elige.
/// Se olvida al cerrar sesión: vale para esta entrada, no para la siguiente.
final class ZonaElegidaProvider extends $NotifierProvider<ZonaElegida, Zona?> {
  /// Lo que eligió una persona que tiene las dos zonas; `null` si aún no elige.
  /// Se olvida al cerrar sesión: vale para esta entrada, no para la siguiente.
  ZonaElegidaProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'zonaElegidaProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$zonaElegidaHash();

  @$internal
  @override
  ZonaElegida create() => ZonaElegida();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Zona? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Zona?>(value),
    );
  }
}

String _$zonaElegidaHash() => r'ffbd2e686edfe255d2d54aa5ec5f3008be39e926';

/// Lo que eligió una persona que tiene las dos zonas; `null` si aún no elige.
/// Se olvida al cerrar sesión: vale para esta entrada, no para la siguiente.

abstract class _$ZonaElegida extends $Notifier<Zona?> {
  Zona? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Zona?, Zona?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Zona?, Zona?>,
              Zona?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Zona que se muestra ahora. Mientras la app del cliente no termina de
/// cargar el acceso (que incluye canjear un código de invitación), es la
/// suya: ahí están el ingreso, la espera y el reintento.

@ProviderFor(zonaActual)
final zonaActualProvider = ZonaActualProvider._();

/// Zona que se muestra ahora. Mientras la app del cliente no termina de
/// cargar el acceso (que incluye canjear un código de invitación), es la
/// suya: ahí están el ingreso, la espera y el reintento.

final class ZonaActualProvider extends $FunctionalProvider<Zona, Zona, Zona>
    with $Provider<Zona> {
  /// Zona que se muestra ahora. Mientras la app del cliente no termina de
  /// cargar el acceso (que incluye canjear un código de invitación), es la
  /// suya: ahí están el ingreso, la espera y el reintento.
  ZonaActualProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'zonaActualProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$zonaActualHash();

  @$internal
  @override
  $ProviderElement<Zona> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Zona create(Ref ref) {
    return zonaActual(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Zona value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Zona>(value),
    );
  }
}

String _$zonaActualHash() => r'4eadf70a21c3bf1954962ee88953fcc2d9f4fb37';
