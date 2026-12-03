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
/// desde el aviso de un pedido nuevo o desde la ficha de un cliente).

@ProviderFor(PedidoPorAbrir)
final pedidoPorAbrirProvider = PedidoPorAbrirProvider._();

/// Pedido que hay que abrir al llegar a la pantalla Pedidos (por ejemplo,
/// desde el aviso de un pedido nuevo o desde la ficha de un cliente).
final class PedidoPorAbrirProvider
    extends $NotifierProvider<PedidoPorAbrir, PedidoParaAbrir?> {
  /// Pedido que hay que abrir al llegar a la pantalla Pedidos (por ejemplo,
  /// desde el aviso de un pedido nuevo o desde la ficha de un cliente).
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
  Override overrideWithValue(PedidoParaAbrir? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PedidoParaAbrir?>(value),
    );
  }
}

String _$pedidoPorAbrirHash() => r'd135e6a7243edd8c11055c1870120c3dda7f4b36';

/// Pedido que hay que abrir al llegar a la pantalla Pedidos (por ejemplo,
/// desde el aviso de un pedido nuevo o desde la ficha de un cliente).

abstract class _$PedidoPorAbrir extends $Notifier<PedidoParaAbrir?> {
  PedidoParaAbrir? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<PedidoParaAbrir?, PedidoParaAbrir?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PedidoParaAbrir?, PedidoParaAbrir?>,
              PedidoParaAbrir?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Texto que hay que buscar al llegar a la pantalla Pedidos (por ejemplo,
/// el nombre de un cliente desde su ficha, para ver todos sus pedidos).

@ProviderFor(BusquedaPorAbrir)
final busquedaPorAbrirProvider = BusquedaPorAbrirProvider._();

/// Texto que hay que buscar al llegar a la pantalla Pedidos (por ejemplo,
/// el nombre de un cliente desde su ficha, para ver todos sus pedidos).
final class BusquedaPorAbrirProvider
    extends $NotifierProvider<BusquedaPorAbrir, String?> {
  /// Texto que hay que buscar al llegar a la pantalla Pedidos (por ejemplo,
  /// el nombre de un cliente desde su ficha, para ver todos sus pedidos).
  BusquedaPorAbrirProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'busquedaPorAbrirProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$busquedaPorAbrirHash();

  @$internal
  @override
  BusquedaPorAbrir create() => BusquedaPorAbrir();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$busquedaPorAbrirHash() => r'b1987428215c1eae11df7e643bc85cfcfbfd2cee';

/// Texto que hay que buscar al llegar a la pantalla Pedidos (por ejemplo,
/// el nombre de un cliente desde su ficha, para ver todos sus pedidos).

abstract class _$BusquedaPorAbrir extends $Notifier<String?> {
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

/// Lo que debe cada cliente del distribuidor activo (solo los que deben).

@ProviderFor(deudasClientes)
final deudasClientesProvider = DeudasClientesProvider._();

/// Lo que debe cada cliente del distribuidor activo (solo los que deben).

final class DeudasClientesProvider
    extends
        $FunctionalProvider<
          AsyncValue<Map<String, DeudaCliente>>,
          Map<String, DeudaCliente>,
          FutureOr<Map<String, DeudaCliente>>
        >
    with
        $FutureModifier<Map<String, DeudaCliente>>,
        $FutureProvider<Map<String, DeudaCliente>> {
  /// Lo que debe cada cliente del distribuidor activo (solo los que deben).
  DeudasClientesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'deudasClientesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deudasClientesHash();

  @$internal
  @override
  $FutureProviderElement<Map<String, DeudaCliente>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<Map<String, DeudaCliente>> create(Ref ref) {
    return deudasClientes(ref);
  }
}

String _$deudasClientesHash() => r'f182c02c9911392b948af69511e6a1fdd3e358d8';

/// Pedidos (sin líneas) con los que se arma el resumen de Clientes: último
/// pedido, compras del año e indicadores.

@ProviderFor(pedidosParaClientes)
final pedidosParaClientesProvider = PedidosParaClientesProvider._();

/// Pedidos (sin líneas) con los que se arma el resumen de Clientes: último
/// pedido, compras del año e indicadores.

final class PedidosParaClientesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Pedido>>,
          List<Pedido>,
          FutureOr<List<Pedido>>
        >
    with $FutureModifier<List<Pedido>>, $FutureProvider<List<Pedido>> {
  /// Pedidos (sin líneas) con los que se arma el resumen de Clientes: último
  /// pedido, compras del año e indicadores.
  PedidosParaClientesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pedidosParaClientesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pedidosParaClientesHash();

  @$internal
  @override
  $FutureProviderElement<List<Pedido>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Pedido>> create(Ref ref) {
    return pedidosParaClientes(ref);
  }
}

String _$pedidosParaClientesHash() =>
    r'ab5f6657960dc2a6b711e1d36f67067f388bb02c';

/// Todos los pedidos de un cliente, para su ficha.

@ProviderFor(pedidosDeCliente)
final pedidosDeClienteProvider = PedidosDeClienteFamily._();

/// Todos los pedidos de un cliente, para su ficha.

final class PedidosDeClienteProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Pedido>>,
          List<Pedido>,
          FutureOr<List<Pedido>>
        >
    with $FutureModifier<List<Pedido>>, $FutureProvider<List<Pedido>> {
  /// Todos los pedidos de un cliente, para su ficha.
  PedidosDeClienteProvider._({
    required PedidosDeClienteFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'pedidosDeClienteProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$pedidosDeClienteHash();

  @override
  String toString() {
    return r'pedidosDeClienteProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<Pedido>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Pedido>> create(Ref ref) {
    final argument = this.argument as String;
    return pedidosDeCliente(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is PedidosDeClienteProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$pedidosDeClienteHash() => r'e3f4a6f7fdfe0e97a53b10f419171d458b1ab884';

/// Todos los pedidos de un cliente, para su ficha.

final class PedidosDeClienteFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<Pedido>>, String> {
  PedidosDeClienteFamily._()
    : super(
        retry: null,
        name: r'pedidosDeClienteProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Todos los pedidos de un cliente, para su ficha.

  PedidosDeClienteProvider call(String clienteId) =>
      PedidosDeClienteProvider._(argument: clienteId, from: this);

  @override
  String toString() => r'pedidosDeClienteProvider';
}

/// Los pagos más recientes de un cliente, para su ficha.

@ProviderFor(pagosDeCliente)
final pagosDeClienteProvider = PagosDeClienteFamily._();

/// Los pagos más recientes de un cliente, para su ficha.

final class PagosDeClienteProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Pago>>,
          List<Pago>,
          FutureOr<List<Pago>>
        >
    with $FutureModifier<List<Pago>>, $FutureProvider<List<Pago>> {
  /// Los pagos más recientes de un cliente, para su ficha.
  PagosDeClienteProvider._({
    required PagosDeClienteFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'pagosDeClienteProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$pagosDeClienteHash();

  @override
  String toString() {
    return r'pagosDeClienteProvider'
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
    return pagosDeCliente(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is PagosDeClienteProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$pagosDeClienteHash() => r'7bdb85004134ea8d826ca41305de0595dfd1418c';

/// Los pagos más recientes de un cliente, para su ficha.

final class PagosDeClienteFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<Pago>>, String> {
  PagosDeClienteFamily._()
    : super(
        retry: null,
        name: r'pagosDeClienteProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Los pagos más recientes de un cliente, para su ficha.

  PagosDeClienteProvider call(String clienteId) =>
      PagosDeClienteProvider._(argument: clienteId, from: this);

  @override
  String toString() => r'pagosDeClienteProvider';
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

String _$pedidosEnVivoHash() => r'468e73de2fcce790e46ea1c72d326a2252b03f6b';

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

/// Comprobantes de pago que esperan revisión, del más antiguo al más nuevo.

@ProviderFor(comprobantesPendientes)
final comprobantesPendientesProvider = ComprobantesPendientesProvider._();

/// Comprobantes de pago que esperan revisión, del más antiguo al más nuevo.

final class ComprobantesPendientesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ComprobantePorRevisar>>,
          List<ComprobantePorRevisar>,
          FutureOr<List<ComprobantePorRevisar>>
        >
    with
        $FutureModifier<List<ComprobantePorRevisar>>,
        $FutureProvider<List<ComprobantePorRevisar>> {
  /// Comprobantes de pago que esperan revisión, del más antiguo al más nuevo.
  ComprobantesPendientesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'comprobantesPendientesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$comprobantesPendientesHash();

  @$internal
  @override
  $FutureProviderElement<List<ComprobantePorRevisar>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<ComprobantePorRevisar>> create(Ref ref) {
    return comprobantesPendientes(ref);
  }
}

String _$comprobantesPendientesHash() =>
    r'9c79b7333ace2b72cc30e07d02c0ec346957555d';

/// Ids de los pedidos que tienen un comprobante esperando revisión.

@ProviderFor(pedidosConComprobante)
final pedidosConComprobanteProvider = PedidosConComprobanteProvider._();

/// Ids de los pedidos que tienen un comprobante esperando revisión.

final class PedidosConComprobanteProvider
    extends $FunctionalProvider<Set<String>, Set<String>, Set<String>>
    with $Provider<Set<String>> {
  /// Ids de los pedidos que tienen un comprobante esperando revisión.
  PedidosConComprobanteProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pedidosConComprobanteProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pedidosConComprobanteHash();

  @$internal
  @override
  $ProviderElement<Set<String>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Set<String> create(Ref ref) {
    return pedidosConComprobante(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<String>>(value),
    );
  }
}

String _$pedidosConComprobanteHash() =>
    r'52b364fc0913e5f2b21dde1a2fb4333f6c8b20fa';

/// Comprobantes que la bodega envió por un pedido: el que espera revisión
/// primero.

@ProviderFor(comprobantesDePedido)
final comprobantesDePedidoProvider = ComprobantesDePedidoFamily._();

/// Comprobantes que la bodega envió por un pedido: el que espera revisión
/// primero.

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
  /// Comprobantes que la bodega envió por un pedido: el que espera revisión
  /// primero.
  ComprobantesDePedidoProvider._({
    required ComprobantesDePedidoFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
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
    r'73cebd3da9f4f7085f9fb6582115640ae828106e';

/// Comprobantes que la bodega envió por un pedido: el que espera revisión
/// primero.

final class ComprobantesDePedidoFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<ComprobantePago>>, String> {
  ComprobantesDePedidoFamily._()
    : super(
        retry: null,
        name: r'comprobantesDePedidoProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Comprobantes que la bodega envió por un pedido: el que espera revisión
  /// primero.

  ComprobantesDePedidoProvider call(String pedidoId) =>
      ComprobantesDePedidoProvider._(argument: pedidoId, from: this);

  @override
  String toString() => r'comprobantesDePedidoProvider';
}

/// Dirección temporal de la foto de un comprobante.

@ProviderFor(urlComprobante)
final urlComprobanteProvider = UrlComprobanteFamily._();

/// Dirección temporal de la foto de un comprobante.

final class UrlComprobanteProvider
    extends $FunctionalProvider<AsyncValue<String>, String, FutureOr<String>>
    with $FutureModifier<String>, $FutureProvider<String> {
  /// Dirección temporal de la foto de un comprobante.
  UrlComprobanteProvider._({
    required UrlComprobanteFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'urlComprobanteProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$urlComprobanteHash();

  @override
  String toString() {
    return r'urlComprobanteProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<String> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<String> create(Ref ref) {
    final argument = this.argument as String;
    return urlComprobante(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is UrlComprobanteProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$urlComprobanteHash() => r'2bd5e47bad05a479a3fada132ed513e633711b4e';

/// Dirección temporal de la foto de un comprobante.

final class UrlComprobanteFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<String>, String> {
  UrlComprobanteFamily._()
    : super(
        retry: null,
        name: r'urlComprobanteProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Dirección temporal de la foto de un comprobante.

  UrlComprobanteProvider call(String imagenRuta) =>
      UrlComprobanteProvider._(argument: imagenRuta, from: this);

  @override
  String toString() => r'urlComprobanteProvider';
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
