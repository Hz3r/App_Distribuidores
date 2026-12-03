// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'carrito_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Carrito de la sesión, solo en memoria. Se vacía cuando cambia la
/// membresía activa: otro distribuidor, otra persona o cierre de sesión.
///
/// Mientras [carritoBloqueadoProvider] es `true` (hay un envío sin
/// confirmar), no se puede cambiar.

@ProviderFor(CarritoActual)
final carritoActualProvider = CarritoActualProvider._();

/// Carrito de la sesión, solo en memoria. Se vacía cuando cambia la
/// membresía activa: otro distribuidor, otra persona o cierre de sesión.
///
/// Mientras [carritoBloqueadoProvider] es `true` (hay un envío sin
/// confirmar), no se puede cambiar.
final class CarritoActualProvider
    extends $NotifierProvider<CarritoActual, Carrito> {
  /// Carrito de la sesión, solo en memoria. Se vacía cuando cambia la
  /// membresía activa: otro distribuidor, otra persona o cierre de sesión.
  ///
  /// Mientras [carritoBloqueadoProvider] es `true` (hay un envío sin
  /// confirmar), no se puede cambiar.
  CarritoActualProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'carritoActualProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$carritoActualHash();

  @$internal
  @override
  CarritoActual create() => CarritoActual();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Carrito value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Carrito>(value),
    );
  }
}

String _$carritoActualHash() => r'517df529026f1a4852d39943d18eea9d2aa66908';

/// Carrito de la sesión, solo en memoria. Se vacía cuando cambia la
/// membresía activa: otro distribuidor, otra persona o cierre de sesión.
///
/// Mientras [carritoBloqueadoProvider] es `true` (hay un envío sin
/// confirmar), no se puede cambiar.

abstract class _$CarritoActual extends $Notifier<Carrito> {
  Carrito build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Carrito, Carrito>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Carrito, Carrito>,
              Carrito,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Entrega, pago y nota del pedido en curso. Tiene el mismo ciclo de vida
/// que el carrito: vuelve a los valores por defecto al cambiar la membresía
/// activa. No cambia mientras [carritoBloqueadoProvider] es `true`.

@ProviderFor(OpcionesPedidoActuales)
final opcionesPedidoActualesProvider = OpcionesPedidoActualesProvider._();

/// Entrega, pago y nota del pedido en curso. Tiene el mismo ciclo de vida
/// que el carrito: vuelve a los valores por defecto al cambiar la membresía
/// activa. No cambia mientras [carritoBloqueadoProvider] es `true`.
final class OpcionesPedidoActualesProvider
    extends $NotifierProvider<OpcionesPedidoActuales, OpcionesPedido> {
  /// Entrega, pago y nota del pedido en curso. Tiene el mismo ciclo de vida
  /// que el carrito: vuelve a los valores por defecto al cambiar la membresía
  /// activa. No cambia mientras [carritoBloqueadoProvider] es `true`.
  OpcionesPedidoActualesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'opcionesPedidoActualesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$opcionesPedidoActualesHash();

  @$internal
  @override
  OpcionesPedidoActuales create() => OpcionesPedidoActuales();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OpcionesPedido value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OpcionesPedido>(value),
    );
  }
}

String _$opcionesPedidoActualesHash() =>
    r'e8765c0703fbe0c332b99943786d584a196b76d0';

/// Entrega, pago y nota del pedido en curso. Tiene el mismo ciclo de vida
/// que el carrito: vuelve a los valores por defecto al cambiar la membresía
/// activa. No cambia mientras [carritoBloqueadoProvider] es `true`.

abstract class _$OpcionesPedidoActuales extends $Notifier<OpcionesPedido> {
  OpcionesPedido build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<OpcionesPedido, OpcionesPedido>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<OpcionesPedido, OpcionesPedido>,
              OpcionesPedido,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// El carrito no se puede editar: un envío quedó sin confirmar y no se sabe
/// si el pedido se creó. Vuelve a `false` al cambiar la membresía activa.

@ProviderFor(CarritoBloqueado)
final carritoBloqueadoProvider = CarritoBloqueadoProvider._();

/// El carrito no se puede editar: un envío quedó sin confirmar y no se sabe
/// si el pedido se creó. Vuelve a `false` al cambiar la membresía activa.
final class CarritoBloqueadoProvider
    extends $NotifierProvider<CarritoBloqueado, bool> {
  /// El carrito no se puede editar: un envío quedó sin confirmar y no se sabe
  /// si el pedido se creó. Vuelve a `false` al cambiar la membresía activa.
  CarritoBloqueadoProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'carritoBloqueadoProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$carritoBloqueadoHash();

  @$internal
  @override
  CarritoBloqueado create() => CarritoBloqueado();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$carritoBloqueadoHash() => r'b861531617ab8745ea497d56688ec5620cca4007';

/// El carrito no se puede editar: un envío quedó sin confirmar y no se sabe
/// si el pedido se creó. Vuelve a `false` al cambiar la membresía activa.

abstract class _$CarritoBloqueado extends $Notifier<bool> {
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

/// Repositorio inyectable; las pruebas lo reemplazan con un doble.

@ProviderFor(creditoRepositorio)
final creditoRepositorioProvider = CreditoRepositorioProvider._();

/// Repositorio inyectable; las pruebas lo reemplazan con un doble.

final class CreditoRepositorioProvider
    extends
        $FunctionalProvider<
          CreditoRepositorio,
          CreditoRepositorio,
          CreditoRepositorio
        >
    with $Provider<CreditoRepositorio> {
  /// Repositorio inyectable; las pruebas lo reemplazan con un doble.
  CreditoRepositorioProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'creditoRepositorioProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$creditoRepositorioHash();

  @$internal
  @override
  $ProviderElement<CreditoRepositorio> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CreditoRepositorio create(Ref ref) {
    return creditoRepositorio(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CreditoRepositorio value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CreditoRepositorio>(value),
    );
  }
}

String _$creditoRepositorioHash() =>
    r'3bd5506485b1ced9010287148bb88fa5866a4ab3';

/// Lo que la bodega [clienteId] debe a crédito a [distribuidorId], en
/// céntimos. Sin reintentos automáticos: un fallo se ve de inmediato.

@ProviderFor(deudaCredito)
final deudaCreditoProvider = DeudaCreditoFamily._();

/// Lo que la bodega [clienteId] debe a crédito a [distribuidorId], en
/// céntimos. Sin reintentos automáticos: un fallo se ve de inmediato.

final class DeudaCreditoProvider
    extends $FunctionalProvider<AsyncValue<int>, int, FutureOr<int>>
    with $FutureModifier<int>, $FutureProvider<int> {
  /// Lo que la bodega [clienteId] debe a crédito a [distribuidorId], en
  /// céntimos. Sin reintentos automáticos: un fallo se ve de inmediato.
  DeudaCreditoProvider._({
    required DeudaCreditoFamily super.from,
    required (String, String) super.argument,
  }) : super(
         retry: sinReintentos,
         name: r'deudaCreditoProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$deudaCreditoHash();

  @override
  String toString() {
    return r'deudaCreditoProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<int> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<int> create(Ref ref) {
    final argument = this.argument as (String, String);
    return deudaCredito(ref, argument.$1, argument.$2);
  }

  @override
  bool operator ==(Object other) {
    return other is DeudaCreditoProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$deudaCreditoHash() => r'38bcd60e5bd8a4ae9057ffc8a49eb5d60b04cb99';

/// Lo que la bodega [clienteId] debe a crédito a [distribuidorId], en
/// céntimos. Sin reintentos automáticos: un fallo se ve de inmediato.

final class DeudaCreditoFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<int>, (String, String)> {
  DeudaCreditoFamily._()
    : super(
        retry: sinReintentos,
        name: r'deudaCreditoProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Lo que la bodega [clienteId] debe a crédito a [distribuidorId], en
  /// céntimos. Sin reintentos automáticos: un fallo se ve de inmediato.

  DeudaCreditoProvider call(String distribuidorId, String clienteId) =>
      DeudaCreditoProvider._(argument: (distribuidorId, clienteId), from: this);

  @override
  String toString() => r'deudaCreditoProvider';
}

/// Repositorio inyectable; las pruebas lo reemplazan con un doble.

@ProviderFor(comprobantesRepositorio)
final comprobantesRepositorioProvider = ComprobantesRepositorioProvider._();

/// Repositorio inyectable; las pruebas lo reemplazan con un doble.

final class ComprobantesRepositorioProvider
    extends
        $FunctionalProvider<
          ComprobantesRepositorio,
          ComprobantesRepositorio,
          ComprobantesRepositorio
        >
    with $Provider<ComprobantesRepositorio> {
  /// Repositorio inyectable; las pruebas lo reemplazan con un doble.
  ComprobantesRepositorioProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'comprobantesRepositorioProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$comprobantesRepositorioHash();

  @$internal
  @override
  $ProviderElement<ComprobantesRepositorio> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ComprobantesRepositorio create(Ref ref) {
    return comprobantesRepositorio(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ComprobantesRepositorio value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ComprobantesRepositorio>(value),
    );
  }
}

String _$comprobantesRepositorioHash() =>
    r'8e9e2a9ba6f1e9eb89b1dd22c107112c69efb821';

/// Adjunta el comprobante de pago al pedido en curso: abre la cámara o la
/// galería, sube la imagen y deja su ruta en las opciones del pedido.
/// [state] es `true` mientras se elige o se sube; otra llamada se ignora.
/// Se reinicia al cambiar la membresía activa.

@ProviderFor(SubidaComprobante)
final subidaComprobanteProvider = SubidaComprobanteProvider._();

/// Adjunta el comprobante de pago al pedido en curso: abre la cámara o la
/// galería, sube la imagen y deja su ruta en las opciones del pedido.
/// [state] es `true` mientras se elige o se sube; otra llamada se ignora.
/// Se reinicia al cambiar la membresía activa.
final class SubidaComprobanteProvider
    extends $NotifierProvider<SubidaComprobante, bool> {
  /// Adjunta el comprobante de pago al pedido en curso: abre la cámara o la
  /// galería, sube la imagen y deja su ruta en las opciones del pedido.
  /// [state] es `true` mientras se elige o se sube; otra llamada se ignora.
  /// Se reinicia al cambiar la membresía activa.
  SubidaComprobanteProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'subidaComprobanteProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$subidaComprobanteHash();

  @$internal
  @override
  SubidaComprobante create() => SubidaComprobante();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$subidaComprobanteHash() => r'2a747913c3e0dc714b76caf48ef90ccfb46afd78';

/// Adjunta el comprobante de pago al pedido en curso: abre la cámara o la
/// galería, sube la imagen y deja su ruta en las opciones del pedido.
/// [state] es `true` mientras se elige o se sube; otra llamada se ignora.
/// Se reinicia al cambiar la membresía activa.

abstract class _$SubidaComprobante extends $Notifier<bool> {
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
