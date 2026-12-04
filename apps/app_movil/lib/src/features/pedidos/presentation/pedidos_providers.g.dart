// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pedidos_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Repositorio inyectable; las pruebas lo reemplazan con un doble.
///
/// Es el único lugar de `presentation` de los pedidos que construye la
/// implementación de `data`.

@ProviderFor(pedidosRepositorio)
final pedidosRepositorioProvider = PedidosRepositorioProvider._();

/// Repositorio inyectable; las pruebas lo reemplazan con un doble.
///
/// Es el único lugar de `presentation` de los pedidos que construye la
/// implementación de `data`.

final class PedidosRepositorioProvider
    extends
        $FunctionalProvider<
          PedidosRepositorio,
          PedidosRepositorio,
          PedidosRepositorio
        >
    with $Provider<PedidosRepositorio> {
  /// Repositorio inyectable; las pruebas lo reemplazan con un doble.
  ///
  /// Es el único lugar de `presentation` de los pedidos que construye la
  /// implementación de `data`.
  PedidosRepositorioProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pedidosRepositorioProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pedidosRepositorioHash();

  @$internal
  @override
  $ProviderElement<PedidosRepositorio> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PedidosRepositorio create(Ref ref) {
    return pedidosRepositorio(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PedidosRepositorio value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PedidosRepositorio>(value),
    );
  }
}

String _$pedidosRepositorioHash() =>
    r'f42e87dcaed3b20ec5cdcf6dc8b965a054a71b83';

/// El pedido [id] de la bodega activa, con sus líneas y eventos; `null` si no
/// existe. Se vuelve a leer al cambiar de distribuidor o de bodega. Sin
/// membresía de bodega activa falla con [StateError]. Sin reintentos
/// automáticos.
///
/// Las pantallas solo muestran un pedido de la bodega activa (ver
/// [Pedido.distribuidorId] y [Pedido.clienteId]): al cambiar de membresía,
/// Riverpod conserva el anterior mientras llega el nuevo.

@ProviderFor(pedidoPorId)
final pedidoPorIdProvider = PedidoPorIdFamily._();

/// El pedido [id] de la bodega activa, con sus líneas y eventos; `null` si no
/// existe. Se vuelve a leer al cambiar de distribuidor o de bodega. Sin
/// membresía de bodega activa falla con [StateError]. Sin reintentos
/// automáticos.
///
/// Las pantallas solo muestran un pedido de la bodega activa (ver
/// [Pedido.distribuidorId] y [Pedido.clienteId]): al cambiar de membresía,
/// Riverpod conserva el anterior mientras llega el nuevo.

final class PedidoPorIdProvider
    extends $FunctionalProvider<AsyncValue<Pedido?>, Pedido?, FutureOr<Pedido?>>
    with $FutureModifier<Pedido?>, $FutureProvider<Pedido?> {
  /// El pedido [id] de la bodega activa, con sus líneas y eventos; `null` si no
  /// existe. Se vuelve a leer al cambiar de distribuidor o de bodega. Sin
  /// membresía de bodega activa falla con [StateError]. Sin reintentos
  /// automáticos.
  ///
  /// Las pantallas solo muestran un pedido de la bodega activa (ver
  /// [Pedido.distribuidorId] y [Pedido.clienteId]): al cambiar de membresía,
  /// Riverpod conserva el anterior mientras llega el nuevo.
  PedidoPorIdProvider._({
    required PedidoPorIdFamily super.from,
    required String super.argument,
  }) : super(
         retry: sinReintentos,
         name: r'pedidoPorIdProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$pedidoPorIdHash();

  @override
  String toString() {
    return r'pedidoPorIdProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Pedido?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Pedido?> create(Ref ref) {
    final argument = this.argument as String;
    return pedidoPorId(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is PedidoPorIdProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$pedidoPorIdHash() => r'e9eab30d44ae3c2d95d88ab22bd9690d327efce9';

/// El pedido [id] de la bodega activa, con sus líneas y eventos; `null` si no
/// existe. Se vuelve a leer al cambiar de distribuidor o de bodega. Sin
/// membresía de bodega activa falla con [StateError]. Sin reintentos
/// automáticos.
///
/// Las pantallas solo muestran un pedido de la bodega activa (ver
/// [Pedido.distribuidorId] y [Pedido.clienteId]): al cambiar de membresía,
/// Riverpod conserva el anterior mientras llega el nuevo.

final class PedidoPorIdFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Pedido?>, String> {
  PedidoPorIdFamily._()
    : super(
        retry: sinReintentos,
        name: r'pedidoPorIdProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// El pedido [id] de la bodega activa, con sus líneas y eventos; `null` si no
  /// existe. Se vuelve a leer al cambiar de distribuidor o de bodega. Sin
  /// membresía de bodega activa falla con [StateError]. Sin reintentos
  /// automáticos.
  ///
  /// Las pantallas solo muestran un pedido de la bodega activa (ver
  /// [Pedido.distribuidorId] y [Pedido.clienteId]): al cambiar de membresía,
  /// Riverpod conserva el anterior mientras llega el nuevo.

  PedidoPorIdProvider call(String id) =>
      PedidoPorIdProvider._(argument: id, from: this);

  @override
  String toString() => r'pedidoPorIdProvider';
}

/// Cancela pedidos de la bodega. Un pedido a la vez: mientras hay una
/// cancelación en curso, [state] es `true` y otra se ignora.

@ProviderFor(CancelacionPedido)
final cancelacionPedidoProvider = CancelacionPedidoProvider._();

/// Cancela pedidos de la bodega. Un pedido a la vez: mientras hay una
/// cancelación en curso, [state] es `true` y otra se ignora.
final class CancelacionPedidoProvider
    extends $NotifierProvider<CancelacionPedido, bool> {
  /// Cancela pedidos de la bodega. Un pedido a la vez: mientras hay una
  /// cancelación en curso, [state] es `true` y otra se ignora.
  CancelacionPedidoProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cancelacionPedidoProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cancelacionPedidoHash();

  @$internal
  @override
  CancelacionPedido create() => CancelacionPedido();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$cancelacionPedidoHash() => r'5031fe0cae8438b445f7bcc13d62014e526e87f5';

/// Cancela pedidos de la bodega. Un pedido a la vez: mientras hay una
/// cancelación en curso, [state] es `true` y otra se ignora.

abstract class _$CancelacionPedido extends $Notifier<bool> {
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
