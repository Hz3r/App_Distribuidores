// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'envio_pedido.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Tiempo de espera del envío; las pruebas lo reemplazan por uno corto.

@ProviderFor(tiempoEsperaEnvio)
final tiempoEsperaEnvioProvider = TiempoEsperaEnvioProvider._();

/// Tiempo de espera del envío; las pruebas lo reemplazan por uno corto.

final class TiempoEsperaEnvioProvider
    extends $FunctionalProvider<Duration, Duration, Duration>
    with $Provider<Duration> {
  /// Tiempo de espera del envío; las pruebas lo reemplazan por uno corto.
  TiempoEsperaEnvioProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tiempoEsperaEnvioProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tiempoEsperaEnvioHash();

  @$internal
  @override
  $ProviderElement<Duration> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Duration create(Ref ref) {
    return tiempoEsperaEnvio(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Duration value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Duration>(value),
    );
  }
}

String _$tiempoEsperaEnvioHash() => r'eb04cd2f5dbf57a27a28e5498a0586d6a37c195f';

/// Envía el carrito como pedido con `crear_pedido`, sin crear nunca dos:
/// ignora una confirmación mientras hay otra en curso, reutiliza la clave de
/// idempotencia en los reintentos y, si no sabe si el pedido llegó, lo busca
/// por su clave antes de dejar editar el carrito.
///
/// Límite conocido: `.timeout` no cancela la petición. Si `crear_pedido`
/// llega a la base después de la última búsqueda por clave, la app no puede
/// detectarlo; cerrar esa ventana exige un cambio en la base de datos. Se
/// acepta: la ventana es pequeña y el carrito queda bloqueado mientras no se
/// sabe (ver [_clavePendiente]).
///
/// Se reinicia al cambiar la membresía activa. Todo lo que ocurre después de
/// un `await` comprueba que no haya habido un reinicio (la [_generacion]
/// sigue siendo la misma, aunque se haya vuelto a la misma membresía) y que
/// la membresía siga siendo la misma; si no, no toca el estado ni el carrito.

@ProviderFor(EnvioPedido)
final envioPedidoProvider = EnvioPedidoProvider._();

/// Envía el carrito como pedido con `crear_pedido`, sin crear nunca dos:
/// ignora una confirmación mientras hay otra en curso, reutiliza la clave de
/// idempotencia en los reintentos y, si no sabe si el pedido llegó, lo busca
/// por su clave antes de dejar editar el carrito.
///
/// Límite conocido: `.timeout` no cancela la petición. Si `crear_pedido`
/// llega a la base después de la última búsqueda por clave, la app no puede
/// detectarlo; cerrar esa ventana exige un cambio en la base de datos. Se
/// acepta: la ventana es pequeña y el carrito queda bloqueado mientras no se
/// sabe (ver [_clavePendiente]).
///
/// Se reinicia al cambiar la membresía activa. Todo lo que ocurre después de
/// un `await` comprueba que no haya habido un reinicio (la [_generacion]
/// sigue siendo la misma, aunque se haya vuelto a la misma membresía) y que
/// la membresía siga siendo la misma; si no, no toca el estado ni el carrito.
final class EnvioPedidoProvider
    extends $NotifierProvider<EnvioPedido, EstadoEnvio> {
  /// Envía el carrito como pedido con `crear_pedido`, sin crear nunca dos:
  /// ignora una confirmación mientras hay otra en curso, reutiliza la clave de
  /// idempotencia en los reintentos y, si no sabe si el pedido llegó, lo busca
  /// por su clave antes de dejar editar el carrito.
  ///
  /// Límite conocido: `.timeout` no cancela la petición. Si `crear_pedido`
  /// llega a la base después de la última búsqueda por clave, la app no puede
  /// detectarlo; cerrar esa ventana exige un cambio en la base de datos. Se
  /// acepta: la ventana es pequeña y el carrito queda bloqueado mientras no se
  /// sabe (ver [_clavePendiente]).
  ///
  /// Se reinicia al cambiar la membresía activa. Todo lo que ocurre después de
  /// un `await` comprueba que no haya habido un reinicio (la [_generacion]
  /// sigue siendo la misma, aunque se haya vuelto a la misma membresía) y que
  /// la membresía siga siendo la misma; si no, no toca el estado ni el carrito.
  EnvioPedidoProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'envioPedidoProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$envioPedidoHash();

  @$internal
  @override
  EnvioPedido create() => EnvioPedido();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(EstadoEnvio value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<EstadoEnvio>(value),
    );
  }
}

String _$envioPedidoHash() => r'081bc935765d6932fb8f2592f41cca90823632ba';

/// Envía el carrito como pedido con `crear_pedido`, sin crear nunca dos:
/// ignora una confirmación mientras hay otra en curso, reutiliza la clave de
/// idempotencia en los reintentos y, si no sabe si el pedido llegó, lo busca
/// por su clave antes de dejar editar el carrito.
///
/// Límite conocido: `.timeout` no cancela la petición. Si `crear_pedido`
/// llega a la base después de la última búsqueda por clave, la app no puede
/// detectarlo; cerrar esa ventana exige un cambio en la base de datos. Se
/// acepta: la ventana es pequeña y el carrito queda bloqueado mientras no se
/// sabe (ver [_clavePendiente]).
///
/// Se reinicia al cambiar la membresía activa. Todo lo que ocurre después de
/// un `await` comprueba que no haya habido un reinicio (la [_generacion]
/// sigue siendo la misma, aunque se haya vuelto a la misma membresía) y que
/// la membresía siga siendo la misma; si no, no toca el estado ni el carrito.

abstract class _$EnvioPedido extends $Notifier<EstadoEnvio> {
  EstadoEnvio build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<EstadoEnvio, EstadoEnvio>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<EstadoEnvio, EstadoEnvio>,
              EstadoEnvio,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
