// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'comprobantes_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Repositorio inyectable; las pruebas lo reemplazan con un doble.
///
/// Es el único lugar de `presentation` de los comprobantes que construye la
/// implementación de `data`.

@ProviderFor(avisosPagoRepositorio)
final avisosPagoRepositorioProvider = AvisosPagoRepositorioProvider._();

/// Repositorio inyectable; las pruebas lo reemplazan con un doble.
///
/// Es el único lugar de `presentation` de los comprobantes que construye la
/// implementación de `data`.

final class AvisosPagoRepositorioProvider
    extends
        $FunctionalProvider<
          AvisosPagoRepositorio,
          AvisosPagoRepositorio,
          AvisosPagoRepositorio
        >
    with $Provider<AvisosPagoRepositorio> {
  /// Repositorio inyectable; las pruebas lo reemplazan con un doble.
  ///
  /// Es el único lugar de `presentation` de los comprobantes que construye la
  /// implementación de `data`.
  AvisosPagoRepositorioProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'avisosPagoRepositorioProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$avisosPagoRepositorioHash();

  @$internal
  @override
  $ProviderElement<AvisosPagoRepositorio> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AvisosPagoRepositorio create(Ref ref) {
    return avisosPagoRepositorio(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AvisosPagoRepositorio value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AvisosPagoRepositorio>(value),
    );
  }
}

String _$avisosPagoRepositorioHash() =>
    r'6e550b29261163554364b04358de602d85246b13';

/// Los comprobantes que la bodega envió por el pedido [pedidoId], del más
/// reciente al más antiguo. Se vuelven a leer cada vez que se vuelve a leer
/// el pedido (al deslizar hacia abajo en su detalle). Sin reintentos
/// automáticos.

@ProviderFor(comprobantesDePedido)
final comprobantesDePedidoProvider = ComprobantesDePedidoFamily._();

/// Los comprobantes que la bodega envió por el pedido [pedidoId], del más
/// reciente al más antiguo. Se vuelven a leer cada vez que se vuelve a leer
/// el pedido (al deslizar hacia abajo en su detalle). Sin reintentos
/// automáticos.

final class ComprobantesDePedidoProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ComprobantePago>>,
          List<ComprobantePago>,
          FutureOr<List<ComprobantePago>>
        >
    with
        $FutureModifier<List<ComprobantePago>>,
        $FutureProvider<List<ComprobantePago>> {
  /// Los comprobantes que la bodega envió por el pedido [pedidoId], del más
  /// reciente al más antiguo. Se vuelven a leer cada vez que se vuelve a leer
  /// el pedido (al deslizar hacia abajo en su detalle). Sin reintentos
  /// automáticos.
  ComprobantesDePedidoProvider._({
    required ComprobantesDePedidoFamily super.from,
    required String super.argument,
  }) : super(
         retry: sinReintentos,
         name: r'comprobantesDePedidoProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$comprobantesDePedidoHash();

  @override
  String toString() {
    return r'comprobantesDePedidoProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<ComprobantePago>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<ComprobantePago>> create(Ref ref) {
    final argument = this.argument as String;
    return comprobantesDePedido(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ComprobantesDePedidoProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$comprobantesDePedidoHash() =>
    r'8a41d83e44fa5a9c45d67f553fb42291b6d39a2f';

/// Los comprobantes que la bodega envió por el pedido [pedidoId], del más
/// reciente al más antiguo. Se vuelven a leer cada vez que se vuelve a leer
/// el pedido (al deslizar hacia abajo en su detalle). Sin reintentos
/// automáticos.

final class ComprobantesDePedidoFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<ComprobantePago>>, String> {
  ComprobantesDePedidoFamily._()
    : super(
        retry: sinReintentos,
        name: r'comprobantesDePedidoProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Los comprobantes que la bodega envió por el pedido [pedidoId], del más
  /// reciente al más antiguo. Se vuelven a leer cada vez que se vuelve a leer
  /// el pedido (al deslizar hacia abajo en su detalle). Sin reintentos
  /// automáticos.

  ComprobantesDePedidoProvider call(String pedidoId) =>
      ComprobantesDePedidoProvider._(argument: pedidoId, from: this);

  @override
  String toString() => r'comprobantesDePedidoProvider';
}
