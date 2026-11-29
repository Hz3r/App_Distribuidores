// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'lista_pedidos.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Filtro elegido en "Mis pedidos". Se conserva mientras la app vive y vuelve
/// a [FiltroPedidos.todos] al cambiar de distribuidor.

@ProviderFor(FiltroPedidosActual)
final filtroPedidosActualProvider = FiltroPedidosActualProvider._();

/// Filtro elegido en "Mis pedidos". Se conserva mientras la app vive y vuelve
/// a [FiltroPedidos.todos] al cambiar de distribuidor.
final class FiltroPedidosActualProvider
    extends $NotifierProvider<FiltroPedidosActual, FiltroPedidos> {
  /// Filtro elegido en "Mis pedidos". Se conserva mientras la app vive y vuelve
  /// a [FiltroPedidos.todos] al cambiar de distribuidor.
  FiltroPedidosActualProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'filtroPedidosActualProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$filtroPedidosActualHash();

  @$internal
  @override
  FiltroPedidosActual create() => FiltroPedidosActual();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FiltroPedidos value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FiltroPedidos>(value),
    );
  }
}

String _$filtroPedidosActualHash() =>
    r'bf54bff0c82a135bd73f65f9a790306363ab2d29';

/// Filtro elegido en "Mis pedidos". Se conserva mientras la app vive y vuelve
/// a [FiltroPedidos.todos] al cambiar de distribuidor.

abstract class _$FiltroPedidosActual extends $Notifier<FiltroPedidos> {
  FiltroPedidos build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<FiltroPedidos, FiltroPedidos>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<FiltroPedidos, FiltroPedidos>,
              FiltroPedidos,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Los pedidos de la bodega activa con el filtro actual, de a
/// [tamanoPaginaPedidos]. Se vuelve a pedir desde cero al cambiar de
/// distribuidor, de bodega o de filtro, y con `ref.invalidate`. Sin una
/// bodega activa falla con [StateError]. Sin reintentos automáticos.

@ProviderFor(ListaPedidos)
final listaPedidosProvider = ListaPedidosProvider._();

/// Los pedidos de la bodega activa con el filtro actual, de a
/// [tamanoPaginaPedidos]. Se vuelve a pedir desde cero al cambiar de
/// distribuidor, de bodega o de filtro, y con `ref.invalidate`. Sin una
/// bodega activa falla con [StateError]. Sin reintentos automáticos.
final class ListaPedidosProvider
    extends $AsyncNotifierProvider<ListaPedidos, PaginaPedidos> {
  /// Los pedidos de la bodega activa con el filtro actual, de a
  /// [tamanoPaginaPedidos]. Se vuelve a pedir desde cero al cambiar de
  /// distribuidor, de bodega o de filtro, y con `ref.invalidate`. Sin una
  /// bodega activa falla con [StateError]. Sin reintentos automáticos.
  ListaPedidosProvider._()
    : super(
        from: null,
        argument: null,
        retry: sinReintentos,
        name: r'listaPedidosProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$listaPedidosHash();

  @$internal
  @override
  ListaPedidos create() => ListaPedidos();
}

String _$listaPedidosHash() => r'e68660a908bcddeb632e29222d60a5b475dfb016';

/// Los pedidos de la bodega activa con el filtro actual, de a
/// [tamanoPaginaPedidos]. Se vuelve a pedir desde cero al cambiar de
/// distribuidor, de bodega o de filtro, y con `ref.invalidate`. Sin una
/// bodega activa falla con [StateError]. Sin reintentos automáticos.

abstract class _$ListaPedidos extends $AsyncNotifier<PaginaPedidos> {
  FutureOr<PaginaPedidos> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<PaginaPedidos>, PaginaPedidos>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<PaginaPedidos>, PaginaPedidos>,
              AsyncValue<PaginaPedidos>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
