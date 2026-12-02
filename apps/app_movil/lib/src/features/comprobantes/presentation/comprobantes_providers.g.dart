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

@ProviderFor(comprobantesRepositorio)
final comprobantesRepositorioProvider = ComprobantesRepositorioProvider._();

/// Repositorio inyectable; las pruebas lo reemplazan con un doble.
///
/// Es el único lugar de `presentation` de los comprobantes que construye la
/// implementación de `data`.

final class ComprobantesRepositorioProvider
    extends
        $FunctionalProvider<
          ComprobantesRepositorio,
          ComprobantesRepositorio,
          ComprobantesRepositorio
        >
    with $Provider<ComprobantesRepositorio> {
  /// Repositorio inyectable; las pruebas lo reemplazan con un doble.
  ///
  /// Es el único lugar de `presentation` de los comprobantes que construye la
  /// implementación de `data`.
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

/// Cámara y galería del teléfono; las pruebas lo reemplazan con un doble.

@ProviderFor(selectorFoto)
final selectorFotoProvider = SelectorFotoProvider._();

/// Cámara y galería del teléfono; las pruebas lo reemplazan con un doble.

final class SelectorFotoProvider
    extends $FunctionalProvider<SelectorFoto, SelectorFoto, SelectorFoto>
    with $Provider<SelectorFoto> {
  /// Cámara y galería del teléfono; las pruebas lo reemplazan con un doble.
  SelectorFotoProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'selectorFotoProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$selectorFotoHash();

  @$internal
  @override
  $ProviderElement<SelectorFoto> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SelectorFoto create(Ref ref) {
    return selectorFoto(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SelectorFoto value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SelectorFoto>(value),
    );
  }
}

String _$selectorFotoHash() => r'0a6fe27e5e54a2f3cfe8f0342f47a232a4e31c7f';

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
    r'85b74a339d4722107a18c9d38ab27195776550fb';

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
