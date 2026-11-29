// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cuenta_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Repositorio inyectable; las pruebas lo reemplazan con un doble.
///
/// Es el único lugar de `presentation` de los pagos que construye la
/// implementación de `data`.

@ProviderFor(cuentaRepositorio)
final cuentaRepositorioProvider = CuentaRepositorioProvider._();

/// Repositorio inyectable; las pruebas lo reemplazan con un doble.
///
/// Es el único lugar de `presentation` de los pagos que construye la
/// implementación de `data`.

final class CuentaRepositorioProvider
    extends
        $FunctionalProvider<
          CuentaRepositorio,
          CuentaRepositorio,
          CuentaRepositorio
        >
    with $Provider<CuentaRepositorio> {
  /// Repositorio inyectable; las pruebas lo reemplazan con un doble.
  ///
  /// Es el único lugar de `presentation` de los pagos que construye la
  /// implementación de `data`.
  CuentaRepositorioProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cuentaRepositorioProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cuentaRepositorioHash();

  @$internal
  @override
  $ProviderElement<CuentaRepositorio> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CuentaRepositorio create(Ref ref) {
    return cuentaRepositorio(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CuentaRepositorio value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CuentaRepositorio>(value),
    );
  }
}

String _$cuentaRepositorioHash() => r'42158da7014dc279bfc3d14e31dd61a98b53f5c8';

/// Lo que debe la bodega activa: sus pedidos con saldo y el crédito de su
/// membresía (las cifras salen de [EstadoCuentaDe.estadoA]). Se vuelve a
/// leer al cambiar de distribuidor o de bodega y con `ref.invalidate`. Sin
/// una membresía de bodega activa falla con [StateError]. Sin reintentos
/// automáticos.

@ProviderFor(estadoCuenta)
final estadoCuentaProvider = EstadoCuentaProvider._();

/// Lo que debe la bodega activa: sus pedidos con saldo y el crédito de su
/// membresía (las cifras salen de [EstadoCuentaDe.estadoA]). Se vuelve a
/// leer al cambiar de distribuidor o de bodega y con `ref.invalidate`. Sin
/// una membresía de bodega activa falla con [StateError]. Sin reintentos
/// automáticos.

final class EstadoCuentaProvider
    extends
        $FunctionalProvider<
          AsyncValue<EstadoCuentaDe>,
          EstadoCuentaDe,
          FutureOr<EstadoCuentaDe>
        >
    with $FutureModifier<EstadoCuentaDe>, $FutureProvider<EstadoCuentaDe> {
  /// Lo que debe la bodega activa: sus pedidos con saldo y el crédito de su
  /// membresía (las cifras salen de [EstadoCuentaDe.estadoA]). Se vuelve a
  /// leer al cambiar de distribuidor o de bodega y con `ref.invalidate`. Sin
  /// una membresía de bodega activa falla con [StateError]. Sin reintentos
  /// automáticos.
  EstadoCuentaProvider._()
    : super(
        from: null,
        argument: null,
        retry: sinReintentos,
        name: r'estadoCuentaProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$estadoCuentaHash();

  @$internal
  @override
  $FutureProviderElement<EstadoCuentaDe> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<EstadoCuentaDe> create(Ref ref) {
    return estadoCuenta(ref);
  }
}

String _$estadoCuentaHash() => r'7ccf5264e38542c14ec0b84977e19b1acfaac21b';

/// Los pagos de la bodega activa, de a [tamanoPaginaPagos]. Se vuelve a pedir
/// desde cero al cambiar de distribuidor o de bodega y con `ref.invalidate`.
/// Sin una bodega activa falla con [StateError]. Sin reintentos automáticos.

@ProviderFor(ListaPagos)
final listaPagosProvider = ListaPagosProvider._();

/// Los pagos de la bodega activa, de a [tamanoPaginaPagos]. Se vuelve a pedir
/// desde cero al cambiar de distribuidor o de bodega y con `ref.invalidate`.
/// Sin una bodega activa falla con [StateError]. Sin reintentos automáticos.
final class ListaPagosProvider
    extends $AsyncNotifierProvider<ListaPagos, PaginaPagos> {
  /// Los pagos de la bodega activa, de a [tamanoPaginaPagos]. Se vuelve a pedir
  /// desde cero al cambiar de distribuidor o de bodega y con `ref.invalidate`.
  /// Sin una bodega activa falla con [StateError]. Sin reintentos automáticos.
  ListaPagosProvider._()
    : super(
        from: null,
        argument: null,
        retry: sinReintentos,
        name: r'listaPagosProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$listaPagosHash();

  @$internal
  @override
  ListaPagos create() => ListaPagos();
}

String _$listaPagosHash() => r'796cd39e51591ddc04d9d7afe397aaa094aba59c';

/// Los pagos de la bodega activa, de a [tamanoPaginaPagos]. Se vuelve a pedir
/// desde cero al cambiar de distribuidor o de bodega y con `ref.invalidate`.
/// Sin una bodega activa falla con [StateError]. Sin reintentos automáticos.

abstract class _$ListaPagos extends $AsyncNotifier<PaginaPagos> {
  FutureOr<PaginaPagos> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<PaginaPagos>, PaginaPagos>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<PaginaPagos>, PaginaPagos>,
              AsyncValue<PaginaPagos>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Los pagos del pedido [pedidoId] del distribuidor activo, del más antiguo
/// al más reciente (los anulados incluidos). Se vuelve a leer al cambiar de
/// distribuidor. Sin un distribuidor activo falla con [StateError]. Sin
/// reintentos automáticos.
///
/// Las pantallas solo muestran los pagos de la bodega activa (ver
/// [Pago.distribuidorId] y [Pago.clienteId]): al cambiar de membresía,
/// Riverpod conserva los anteriores mientras llegan los nuevos.

@ProviderFor(pagosDePedido)
final pagosDePedidoProvider = PagosDePedidoFamily._();

/// Los pagos del pedido [pedidoId] del distribuidor activo, del más antiguo
/// al más reciente (los anulados incluidos). Se vuelve a leer al cambiar de
/// distribuidor. Sin un distribuidor activo falla con [StateError]. Sin
/// reintentos automáticos.
///
/// Las pantallas solo muestran los pagos de la bodega activa (ver
/// [Pago.distribuidorId] y [Pago.clienteId]): al cambiar de membresía,
/// Riverpod conserva los anteriores mientras llegan los nuevos.

final class PagosDePedidoProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Pago>>,
          List<Pago>,
          FutureOr<List<Pago>>
        >
    with $FutureModifier<List<Pago>>, $FutureProvider<List<Pago>> {
  /// Los pagos del pedido [pedidoId] del distribuidor activo, del más antiguo
  /// al más reciente (los anulados incluidos). Se vuelve a leer al cambiar de
  /// distribuidor. Sin un distribuidor activo falla con [StateError]. Sin
  /// reintentos automáticos.
  ///
  /// Las pantallas solo muestran los pagos de la bodega activa (ver
  /// [Pago.distribuidorId] y [Pago.clienteId]): al cambiar de membresía,
  /// Riverpod conserva los anteriores mientras llegan los nuevos.
  PagosDePedidoProvider._({
    required PagosDePedidoFamily super.from,
    required String super.argument,
  }) : super(
         retry: sinReintentos,
         name: r'pagosDePedidoProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$pagosDePedidoHash();

  @override
  String toString() {
    return r'pagosDePedidoProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<Pago>> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<List<Pago>> create(Ref ref) {
    final argument = this.argument as String;
    return pagosDePedido(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is PagosDePedidoProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$pagosDePedidoHash() => r'1a21ff02ff7e42626cc89c01028fd550ad907f81';

/// Los pagos del pedido [pedidoId] del distribuidor activo, del más antiguo
/// al más reciente (los anulados incluidos). Se vuelve a leer al cambiar de
/// distribuidor. Sin un distribuidor activo falla con [StateError]. Sin
/// reintentos automáticos.
///
/// Las pantallas solo muestran los pagos de la bodega activa (ver
/// [Pago.distribuidorId] y [Pago.clienteId]): al cambiar de membresía,
/// Riverpod conserva los anteriores mientras llegan los nuevos.

final class PagosDePedidoFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<Pago>>, String> {
  PagosDePedidoFamily._()
    : super(
        retry: sinReintentos,
        name: r'pagosDePedidoProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Los pagos del pedido [pedidoId] del distribuidor activo, del más antiguo
  /// al más reciente (los anulados incluidos). Se vuelve a leer al cambiar de
  /// distribuidor. Sin un distribuidor activo falla con [StateError]. Sin
  /// reintentos automáticos.
  ///
  /// Las pantallas solo muestran los pagos de la bodega activa (ver
  /// [Pago.distribuidorId] y [Pago.clienteId]): al cambiar de membresía,
  /// Riverpod conserva los anteriores mientras llegan los nuevos.

  PagosDePedidoProvider call(String pedidoId) =>
      PagosDePedidoProvider._(argument: pedidoId, from: this);

  @override
  String toString() => r'pagosDePedidoProvider';
}
