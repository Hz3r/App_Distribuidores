// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'envio_pedido.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Envía el carrito como pedido con `crear_pedido`, sin crear nunca dos:
/// ignora una confirmación mientras hay otra en curso, reutiliza la clave de
/// idempotencia en los reintentos y, si no sabe si el pedido llegó, lo busca
/// por su clave antes de dejar editar el carrito.
///
/// Se reinicia al cambiar la membresía activa. Todo lo que ocurre después de
/// un `await` comprueba que la membresía siga siendo la misma; si cambió, no
/// toca el estado ni el carrito (ya son de otra bodega).

@ProviderFor(EnvioPedido)
final envioPedidoProvider = EnvioPedidoProvider._();

/// Envía el carrito como pedido con `crear_pedido`, sin crear nunca dos:
/// ignora una confirmación mientras hay otra en curso, reutiliza la clave de
/// idempotencia en los reintentos y, si no sabe si el pedido llegó, lo busca
/// por su clave antes de dejar editar el carrito.
///
/// Se reinicia al cambiar la membresía activa. Todo lo que ocurre después de
/// un `await` comprueba que la membresía siga siendo la misma; si cambió, no
/// toca el estado ni el carrito (ya son de otra bodega).
final class EnvioPedidoProvider
    extends $NotifierProvider<EnvioPedido, EstadoEnvio> {
  /// Envía el carrito como pedido con `crear_pedido`, sin crear nunca dos:
  /// ignora una confirmación mientras hay otra en curso, reutiliza la clave de
  /// idempotencia en los reintentos y, si no sabe si el pedido llegó, lo busca
  /// por su clave antes de dejar editar el carrito.
  ///
  /// Se reinicia al cambiar la membresía activa. Todo lo que ocurre después de
  /// un `await` comprueba que la membresía siga siendo la misma; si cambió, no
  /// toca el estado ni el carrito (ya son de otra bodega).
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

String _$envioPedidoHash() => r'7962182a4c6141642ad83495c3058acfe9a1e7cb';

/// Envía el carrito como pedido con `crear_pedido`, sin crear nunca dos:
/// ignora una confirmación mientras hay otra en curso, reutiliza la clave de
/// idempotencia en los reintentos y, si no sabe si el pedido llegó, lo busca
/// por su clave antes de dejar editar el carrito.
///
/// Se reinicia al cambiar la membresía activa. Todo lo que ocurre después de
/// un `await` comprueba que la membresía siga siendo la misma; si cambió, no
/// toca el estado ni el carrito (ya son de otra bodega).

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
