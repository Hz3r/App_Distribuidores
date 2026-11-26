// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pedidos_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Repositorio inyectable; las pruebas lo reemplazan con un doble. Único
/// lugar de `presentation` que construye la implementación de `data`.

@ProviderFor(pedidosRepositorio)
final pedidosRepositorioProvider = PedidosRepositorioProvider._();

/// Repositorio inyectable; las pruebas lo reemplazan con un doble. Único
/// lugar de `presentation` que construye la implementación de `data`.

final class PedidosRepositorioProvider
    extends
        $FunctionalProvider<
          PedidosRepositorio,
          PedidosRepositorio,
          PedidosRepositorio
        >
    with $Provider<PedidosRepositorio> {
  /// Repositorio inyectable; las pruebas lo reemplazan con un doble. Único
  /// lugar de `presentation` que construye la implementación de `data`.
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

/// Escucha en vivo de los pedidos; las pruebas la reemplazan con un doble.

@ProviderFor(avisosPedidos)
final avisosPedidosProvider = AvisosPedidosProvider._();

/// Escucha en vivo de los pedidos; las pruebas la reemplazan con un doble.

final class AvisosPedidosProvider
    extends $FunctionalProvider<AvisosPedidos, AvisosPedidos, AvisosPedidos>
    with $Provider<AvisosPedidos> {
  /// Escucha en vivo de los pedidos; las pruebas la reemplazan con un doble.
  AvisosPedidosProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'avisosPedidosProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$avisosPedidosHash();

  @$internal
  @override
  $ProviderElement<AvisosPedidos> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AvisosPedidos create(Ref ref) {
    return avisosPedidos(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AvisosPedidos value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AvisosPedidos>(value),
    );
  }
}

String _$avisosPedidosHash() => r'a3d4a2671a3075ce5d63a6fcc409f28df74b60b5';

/// Cuántos pedidos hay en cada etapa.

@ProviderFor(conteoPedidos)
final conteoPedidosProvider = ConteoPedidosProvider._();

/// Cuántos pedidos hay en cada etapa.

final class ConteoPedidosProvider
    extends
        $FunctionalProvider<
          AsyncValue<Map<GrupoPedidos, int>>,
          Map<GrupoPedidos, int>,
          FutureOr<Map<GrupoPedidos, int>>
        >
    with
        $FutureModifier<Map<GrupoPedidos, int>>,
        $FutureProvider<Map<GrupoPedidos, int>> {
  /// Cuántos pedidos hay en cada etapa.
  ConteoPedidosProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'conteoPedidosProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$conteoPedidosHash();

  @$internal
  @override
  $FutureProviderElement<Map<GrupoPedidos, int>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<Map<GrupoPedidos, int>> create(Ref ref) {
    return conteoPedidos(ref);
  }
}

String _$conteoPedidosHash() => r'd3484d41a1f2e31293caf0b68bdaba41625dee3d';

/// Pedidos de la etapa [grupo] que coinciden con [busqueda], por tandas de
/// [tamanoPaginaPedidos], del más nuevo al más antiguo. Al volver a leerse
/// (por un cambio en vivo o una acción) trae tantos como ya se veían.

@ProviderFor(PaginasPedidos)
final paginasPedidosProvider = PaginasPedidosFamily._();

/// Pedidos de la etapa [grupo] que coinciden con [busqueda], por tandas de
/// [tamanoPaginaPedidos], del más nuevo al más antiguo. Al volver a leerse
/// (por un cambio en vivo o una acción) trae tantos como ya se veían.
final class PaginasPedidosProvider
    extends $AsyncNotifierProvider<PaginasPedidos, ListaPedidos> {
  /// Pedidos de la etapa [grupo] que coinciden con [busqueda], por tandas de
  /// [tamanoPaginaPedidos], del más nuevo al más antiguo. Al volver a leerse
  /// (por un cambio en vivo o una acción) trae tantos como ya se veían.
  PaginasPedidosProvider._({
    required PaginasPedidosFamily super.from,
    required (GrupoPedidos, String) super.argument,
  }) : super(
         retry: null,
         name: r'paginasPedidosProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$paginasPedidosHash();

  @override
  String toString() {
    return r'paginasPedidosProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  PaginasPedidos create() => PaginasPedidos();

  @override
  bool operator ==(Object other) {
    return other is PaginasPedidosProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$paginasPedidosHash() => r'cea136b2ad3b9844f59d33fefd9106cd8c68a249';

/// Pedidos de la etapa [grupo] que coinciden con [busqueda], por tandas de
/// [tamanoPaginaPedidos], del más nuevo al más antiguo. Al volver a leerse
/// (por un cambio en vivo o una acción) trae tantos como ya se veían.

final class PaginasPedidosFamily extends $Family
    with
        $ClassFamilyOverride<
          PaginasPedidos,
          AsyncValue<ListaPedidos>,
          ListaPedidos,
          FutureOr<ListaPedidos>,
          (GrupoPedidos, String)
        > {
  PaginasPedidosFamily._()
    : super(
        retry: null,
        name: r'paginasPedidosProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Pedidos de la etapa [grupo] que coinciden con [busqueda], por tandas de
  /// [tamanoPaginaPedidos], del más nuevo al más antiguo. Al volver a leerse
  /// (por un cambio en vivo o una acción) trae tantos como ya se veían.

  PaginasPedidosProvider call(GrupoPedidos grupo, String busqueda) =>
      PaginasPedidosProvider._(argument: (grupo, busqueda), from: this);

  @override
  String toString() => r'paginasPedidosProvider';
}

/// Pedidos de la etapa [grupo] que coinciden con [busqueda], por tandas de
/// [tamanoPaginaPedidos], del más nuevo al más antiguo. Al volver a leerse
/// (por un cambio en vivo o una acción) trae tantos como ya se veían.

abstract class _$PaginasPedidos extends $AsyncNotifier<ListaPedidos> {
  late final _$args = ref.$arg as (GrupoPedidos, String);
  GrupoPedidos get grupo => _$args.$1;
  String get busqueda => _$args.$2;

  FutureOr<ListaPedidos> build(GrupoPedidos grupo, String busqueda);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<ListaPedidos>, ListaPedidos>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<ListaPedidos>, ListaPedidos>,
              AsyncValue<ListaPedidos>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args.$1, _$args.$2));
  }
}

/// Un pedido con sus líneas y eventos, para el detalle.

@ProviderFor(detallePedido)
final detallePedidoProvider = DetallePedidoFamily._();

/// Un pedido con sus líneas y eventos, para el detalle.

final class DetallePedidoProvider
    extends $FunctionalProvider<AsyncValue<Pedido?>, Pedido?, FutureOr<Pedido?>>
    with $FutureModifier<Pedido?>, $FutureProvider<Pedido?> {
  /// Un pedido con sus líneas y eventos, para el detalle.
  DetallePedidoProvider._({
    required DetallePedidoFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'detallePedidoProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$detallePedidoHash();

  @override
  String toString() {
    return r'detallePedidoProvider'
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
    return detallePedido(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is DetallePedidoProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$detallePedidoHash() => r'9f0a23b5d1786b0bd80a0a0bedcb56049b3bd985';

/// Un pedido con sus líneas y eventos, para el detalle.

final class DetallePedidoFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Pedido?>, String> {
  DetallePedidoFamily._()
    : super(
        retry: null,
        name: r'detallePedidoProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Un pedido con sus líneas y eventos, para el detalle.

  DetallePedidoProvider call(String pedidoId) =>
      DetallePedidoProvider._(argument: pedidoId, from: this);

  @override
  String toString() => r'detallePedidoProvider';
}

/// Pedido que hay que abrir al llegar a la pantalla Pedidos (por ejemplo,
/// desde el aviso de un pedido nuevo).

@ProviderFor(PedidoPorAbrir)
final pedidoPorAbrirProvider = PedidoPorAbrirProvider._();

/// Pedido que hay que abrir al llegar a la pantalla Pedidos (por ejemplo,
/// desde el aviso de un pedido nuevo).
final class PedidoPorAbrirProvider
    extends $NotifierProvider<PedidoPorAbrir, String?> {
  /// Pedido que hay que abrir al llegar a la pantalla Pedidos (por ejemplo,
  /// desde el aviso de un pedido nuevo).
  PedidoPorAbrirProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pedidoPorAbrirProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pedidoPorAbrirHash();

  @$internal
  @override
  PedidoPorAbrir create() => PedidoPorAbrir();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$pedidoPorAbrirHash() => r'819a8ddc96e3536a0c0af471326e17c8d6fc5edd';

/// Pedido que hay que abrir al llegar a la pantalla Pedidos (por ejemplo,
/// desde el aviso de un pedido nuevo).

abstract class _$PedidoPorAbrir extends $Notifier<String?> {
  String? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String?, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String?, String?>,
              String?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Escucha en vivo los pedidos del distribuidor activo mientras haya
/// sesión: refresca lo que cambió y guarda el último pedido nuevo que llegó
/// de otra persona, para avisarlo.

@ProviderFor(PedidosEnVivo)
final pedidosEnVivoProvider = PedidosEnVivoProvider._();

/// Escucha en vivo los pedidos del distribuidor activo mientras haya
/// sesión: refresca lo que cambió y guarda el último pedido nuevo que llegó
/// de otra persona, para avisarlo.
final class PedidosEnVivoProvider
    extends $NotifierProvider<PedidosEnVivo, EstadoEnVivo> {
  /// Escucha en vivo los pedidos del distribuidor activo mientras haya
  /// sesión: refresca lo que cambió y guarda el último pedido nuevo que llegó
  /// de otra persona, para avisarlo.
  PedidosEnVivoProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pedidosEnVivoProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pedidosEnVivoHash();

  @$internal
  @override
  PedidosEnVivo create() => PedidosEnVivo();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(EstadoEnVivo value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<EstadoEnVivo>(value),
    );
  }
}

String _$pedidosEnVivoHash() => r'03a4a9b046a74c12f4e7413a071bf5985c0c68d6';

/// Escucha en vivo los pedidos del distribuidor activo mientras haya
/// sesión: refresca lo que cambió y guarda el último pedido nuevo que llegó
/// de otra persona, para avisarlo.

abstract class _$PedidosEnVivo extends $Notifier<EstadoEnVivo> {
  EstadoEnVivo build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<EstadoEnVivo, EstadoEnVivo>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<EstadoEnVivo, EstadoEnVivo>,
              EstadoEnVivo,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Pagos de un pedido.

@ProviderFor(pagosDePedido)
final pagosDePedidoProvider = PagosDePedidoFamily._();

/// Pagos de un pedido.

final class PagosDePedidoProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Pago>>,
          List<Pago>,
          FutureOr<List<Pago>>
        >
    with $FutureModifier<List<Pago>>, $FutureProvider<List<Pago>> {
  /// Pagos de un pedido.
  PagosDePedidoProvider._({
    required PagosDePedidoFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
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

String _$pagosDePedidoHash() => r'3b7660422c495a574ac5b42e66e7f327e7481316';

/// Pagos de un pedido.

final class PagosDePedidoFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<Pago>>, String> {
  PagosDePedidoFamily._()
    : super(
        retry: null,
        name: r'pagosDePedidoProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Pagos de un pedido.

  PagosDePedidoProvider call(String pedidoId) =>
      PagosDePedidoProvider._(argument: pedidoId, from: this);

  @override
  String toString() => r'pagosDePedidoProvider';
}

/// Escrituras de pedidos y pagos. Cada una vuelve a leer lo que cambió.
/// Lanzan [ErrorPedidos]; la pantalla lo convierte en mensaje con
/// [mensajeDePedidos].
///
/// `keepAlive`: las pantallas lo leen sin escucharlo y sus métodos siguen
/// usando el `ref` después de esperar a la red.

@ProviderFor(accionesPedidos)
final accionesPedidosProvider = AccionesPedidosProvider._();

/// Escrituras de pedidos y pagos. Cada una vuelve a leer lo que cambió.
/// Lanzan [ErrorPedidos]; la pantalla lo convierte en mensaje con
/// [mensajeDePedidos].
///
/// `keepAlive`: las pantallas lo leen sin escucharlo y sus métodos siguen
/// usando el `ref` después de esperar a la red.

final class AccionesPedidosProvider
    extends
        $FunctionalProvider<AccionesPedidos, AccionesPedidos, AccionesPedidos>
    with $Provider<AccionesPedidos> {
  /// Escrituras de pedidos y pagos. Cada una vuelve a leer lo que cambió.
  /// Lanzan [ErrorPedidos]; la pantalla lo convierte en mensaje con
  /// [mensajeDePedidos].
  ///
  /// `keepAlive`: las pantallas lo leen sin escucharlo y sus métodos siguen
  /// usando el `ref` después de esperar a la red.
  AccionesPedidosProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accionesPedidosProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accionesPedidosHash();

  @$internal
  @override
  $ProviderElement<AccionesPedidos> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AccionesPedidos create(Ref ref) {
    return accionesPedidos(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AccionesPedidos value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AccionesPedidos>(value),
    );
  }
}

String _$accionesPedidosHash() => r'7b8ccce7e8ab0a90ad21cf9e9ed635e6359a0afc';
