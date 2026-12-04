// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'control_push.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// El servicio de push del teléfono; las pruebas lo reemplazan con un doble.
/// Sin la configuración de Firebase en el entorno (o fuera de Android e iOS)
/// es uno inactivo: la app funciona igual, sin push.

@ProviderFor(pushServicio)
final pushServicioProvider = PushServicioProvider._();

/// El servicio de push del teléfono; las pruebas lo reemplazan con un doble.
/// Sin la configuración de Firebase en el entorno (o fuera de Android e iOS)
/// es uno inactivo: la app funciona igual, sin push.

final class PushServicioProvider
    extends $FunctionalProvider<PushServicio, PushServicio, PushServicio>
    with $Provider<PushServicio> {
  /// El servicio de push del teléfono; las pruebas lo reemplazan con un doble.
  /// Sin la configuración de Firebase en el entorno (o fuera de Android e iOS)
  /// es uno inactivo: la app funciona igual, sin push.
  PushServicioProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pushServicioProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pushServicioHash();

  @$internal
  @override
  $ProviderElement<PushServicio> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PushServicio create(Ref ref) {
    return pushServicio(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PushServicio value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PushServicio>(value),
    );
  }
}

String _$pushServicioHash() => r'276d4644ea9b0954848f8b7f79090ae6daf36e62';

/// Repositorio inyectable; las pruebas lo reemplazan con un doble.

@ProviderFor(dispositivosRepositorio)
final dispositivosRepositorioProvider = DispositivosRepositorioProvider._();

/// Repositorio inyectable; las pruebas lo reemplazan con un doble.

final class DispositivosRepositorioProvider
    extends
        $FunctionalProvider<
          DispositivosRepositorio,
          DispositivosRepositorio,
          DispositivosRepositorio
        >
    with $Provider<DispositivosRepositorio> {
  /// Repositorio inyectable; las pruebas lo reemplazan con un doble.
  DispositivosRepositorioProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dispositivosRepositorioProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dispositivosRepositorioHash();

  @$internal
  @override
  $ProviderElement<DispositivosRepositorio> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DispositivosRepositorio create(Ref ref) {
    return dispositivosRepositorio(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DispositivosRepositorio value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DispositivosRepositorio>(value),
    );
  }
}

String _$dispositivosRepositorioHash() =>
    r'd2a69c080e395d2d885dd702638aa15a1e240d24';

/// Conecta el push del teléfono con la cuenta: mientras hay una membresía
/// activa, pide permiso, registra el dispositivo (y lo vuelve a registrar si
/// Firebase cambia el token), refresca la campana cuando llega un aviso con
/// la app abierta y publica en [state] cada aviso que la persona toca, para
/// que la app navegue.
///
/// Nada de esto es crítico: cualquier fallo se registra y la app sigue. Se
/// reinicia al cambiar de persona.

@ProviderFor(ControlPush)
final controlPushProvider = ControlPushProvider._();

/// Conecta el push del teléfono con la cuenta: mientras hay una membresía
/// activa, pide permiso, registra el dispositivo (y lo vuelve a registrar si
/// Firebase cambia el token), refresca la campana cuando llega un aviso con
/// la app abierta y publica en [state] cada aviso que la persona toca, para
/// que la app navegue.
///
/// Nada de esto es crítico: cualquier fallo se registra y la app sigue. Se
/// reinicia al cambiar de persona.
final class ControlPushProvider
    extends $NotifierProvider<ControlPush, AperturaPush?> {
  /// Conecta el push del teléfono con la cuenta: mientras hay una membresía
  /// activa, pide permiso, registra el dispositivo (y lo vuelve a registrar si
  /// Firebase cambia el token), refresca la campana cuando llega un aviso con
  /// la app abierta y publica en [state] cada aviso que la persona toca, para
  /// que la app navegue.
  ///
  /// Nada de esto es crítico: cualquier fallo se registra y la app sigue. Se
  /// reinicia al cambiar de persona.
  ControlPushProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'controlPushProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$controlPushHash();

  @$internal
  @override
  ControlPush create() => ControlPush();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AperturaPush? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AperturaPush?>(value),
    );
  }
}

String _$controlPushHash() => r'6920e7bf5f1b38dea12dccb6047afb0b3fb86aa4';

/// Conecta el push del teléfono con la cuenta: mientras hay una membresía
/// activa, pide permiso, registra el dispositivo (y lo vuelve a registrar si
/// Firebase cambia el token), refresca la campana cuando llega un aviso con
/// la app abierta y publica en [state] cada aviso que la persona toca, para
/// que la app navegue.
///
/// Nada de esto es crítico: cualquier fallo se registra y la app sigue. Se
/// reinicia al cambiar de persona.

abstract class _$ControlPush extends $Notifier<AperturaPush?> {
  AperturaPush? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AperturaPush?, AperturaPush?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AperturaPush?, AperturaPush?>,
              AperturaPush?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
