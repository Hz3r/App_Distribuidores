// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notificaciones_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Repositorio inyectable; las pruebas lo reemplazan con un doble.

@ProviderFor(notificacionesRepositorio)
final notificacionesRepositorioProvider = NotificacionesRepositorioProvider._();

/// Repositorio inyectable; las pruebas lo reemplazan con un doble.

final class NotificacionesRepositorioProvider
    extends
        $FunctionalProvider<
          NotificacionesRepositorio,
          NotificacionesRepositorio,
          NotificacionesRepositorio
        >
    with $Provider<NotificacionesRepositorio> {
  /// Repositorio inyectable; las pruebas lo reemplazan con un doble.
  NotificacionesRepositorioProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificacionesRepositorioProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificacionesRepositorioHash();

  @$internal
  @override
  $ProviderElement<NotificacionesRepositorio> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NotificacionesRepositorio create(Ref ref) {
    return notificacionesRepositorio(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NotificacionesRepositorio value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NotificacionesRepositorio>(value),
    );
  }
}

String _$notificacionesRepositorioHash() =>
    r'52edf97d4e57280ac7e639e66cd047e176232075';

/// Las notificaciones más recientes de la persona en el distribuidor activo.
/// Mientras alguien las mira, se vuelven a leer cuando llega una nueva
/// (Realtime). También al cambiar de distribuidor o de cuenta y al
/// invalidarlo. Sin membresía activa falla con [StateError]. Sin reintentos
/// automáticos.

@ProviderFor(notificaciones)
final notificacionesProvider = NotificacionesProvider._();

/// Las notificaciones más recientes de la persona en el distribuidor activo.
/// Mientras alguien las mira, se vuelven a leer cuando llega una nueva
/// (Realtime). También al cambiar de distribuidor o de cuenta y al
/// invalidarlo. Sin membresía activa falla con [StateError]. Sin reintentos
/// automáticos.

final class NotificacionesProvider
    extends
        $FunctionalProvider<
          AsyncValue<NotificacionesDeLaPersona>,
          NotificacionesDeLaPersona,
          FutureOr<NotificacionesDeLaPersona>
        >
    with
        $FutureModifier<NotificacionesDeLaPersona>,
        $FutureProvider<NotificacionesDeLaPersona> {
  /// Las notificaciones más recientes de la persona en el distribuidor activo.
  /// Mientras alguien las mira, se vuelven a leer cuando llega una nueva
  /// (Realtime). También al cambiar de distribuidor o de cuenta y al
  /// invalidarlo. Sin membresía activa falla con [StateError]. Sin reintentos
  /// automáticos.
  NotificacionesProvider._()
    : super(
        from: null,
        argument: null,
        retry: sinReintentos,
        name: r'notificacionesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificacionesHash();

  @$internal
  @override
  $FutureProviderElement<NotificacionesDeLaPersona> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<NotificacionesDeLaPersona> create(Ref ref) {
    return notificaciones(ref);
  }
}

String _$notificacionesHash() => r'ecc024c6e126e5cefb454e8610f51e078ff10f46';
