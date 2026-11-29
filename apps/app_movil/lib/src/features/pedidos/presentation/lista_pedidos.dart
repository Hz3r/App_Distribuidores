import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../shared/lectura_vigente.dart';
import '../../sesion/presentation/sesion_activa.dart';
import '../domain/filtro_pedidos.dart';
import '../domain/pedidos_repositorio.dart';
import 'pedidos_providers.dart';

part 'lista_pedidos.g.dart';

/// Las páginas de "Mis pedidos" cargadas hasta ahora, con la identidad
/// (distribuidor y bodega) y el [filtro] con que se pidieron: la pantalla
/// solo las muestra si siguen siendo los actuales (ver [observarPedidos]).
class PaginaPedidos {
  const PaginaPedidos({
    required this.distribuidorId,
    required this.clienteId,
    required this.filtro,
    required this.pedidos,
    required this.hayMas,
    this.cargandoMas = false,
  });

  final String distribuidorId;
  final String clienteId;
  final FiltroPedidos filtro;

  /// Del más reciente al más antiguo, sin ids repetidos.
  final List<Pedido> pedidos;

  /// La última página llegó completa: puede haber más.
  final bool hayMas;

  /// Se está pidiendo la página siguiente.
  final bool cargandoMas;

  PaginaPedidos copyWith({
    List<Pedido>? pedidos,
    bool? hayMas,
    bool? cargandoMas,
  }) => PaginaPedidos(
    distribuidorId: distribuidorId,
    clienteId: clienteId,
    filtro: filtro,
    pedidos: pedidos ?? this.pedidos,
    hayMas: hayMas ?? this.hayMas,
    cargandoMas: cargandoMas ?? this.cargandoMas,
  );
}

/// Filtro elegido en "Mis pedidos". Se conserva mientras la app vive y vuelve
/// a [FiltroPedidos.todos] al cambiar de distribuidor.
@Riverpod(keepAlive: true)
class FiltroPedidosActual extends _$FiltroPedidosActual {
  @override
  FiltroPedidos build() {
    ref.watch(membresiaActivaProvider.select((m) => m?.distribuidorId));
    return FiltroPedidos.todos;
  }

  void fijar(FiltroPedidos filtro) => state = filtro;
}

/// Los pedidos de la bodega activa con el filtro actual, de a
/// [tamanoPaginaPedidos]. Se vuelve a pedir desde cero al cambiar de
/// distribuidor, de bodega o de filtro, y con `ref.invalidate`. Sin una
/// bodega activa falla con [StateError]. Sin reintentos automáticos.
@Riverpod(retry: sinReintentos)
class ListaPedidos extends _$ListaPedidos {
  /// Hay una llamada de [cargarMas] en curso. Aparte de
  /// [PaginaPedidos.cargandoMas], que un refresco fallido puede dejar
  /// encendido en la página anterior: así "Cargar más" no queda bloqueado.
  bool _enCurso = false;

  @override
  Future<PaginaPedidos> build() async {
    final (:distribuidorId, :clienteId) = ref.watch(
      membresiaActivaProvider.select(
        (m) =>
            (distribuidorId: m?.distribuidorId, clienteId: m?.clienteNegocioId),
      ),
    );
    final filtro = ref.watch(filtroPedidosActualProvider);
    if (distribuidorId == null || clienteId == null) {
      throw StateError('No hay una bodega activa para leer sus pedidos.');
    }
    final pedidos = await ref
        .watch(pedidosRepositorioProvider)
        .listar(
          distribuidorId: distribuidorId,
          clienteId: clienteId,
          estados: filtro.estados,
          desde: 0,
        );
    return PaginaPedidos(
      distribuidorId: distribuidorId,
      clienteId: clienteId,
      filtro: filtro,
      pedidos: pedidos,
      hayMas: pedidos.length >= tamanoPaginaPedidos,
    );
  }

  /// Trae la página siguiente y la agrega, sin repetir pedidos ya cargados
  /// (si llegó un pedido nuevo, el tramo se corre y repite alguno). No hace
  /// nada si ya está cargando o no hay más. Si falla, conserva la lista y
  /// devuelve `false`; si no, `true`.
  Future<bool> cargarMas() async {
    final actual = state.value;
    if (state.isLoading || actual == null) return true;
    if (!actual.hayMas || _enCurso) return true;
    final cargando = actual.copyWith(cargandoMas: true);
    _enCurso = true;
    state = AsyncData(cargando);
    try {
      final traidos = await ref
          .read(pedidosRepositorioProvider)
          .listar(
            distribuidorId: actual.distribuidorId,
            clienteId: actual.clienteId,
            estados: actual.filtro.estados,
            desde: actual.pedidos.length,
          );
      // Si mientras tanto se cambió de filtro o de identidad, o se refrescó
      // la lista, esta página ya no corresponde.
      if (!_sigueSiendo(cargando)) return true;
      final ids = {for (final p in actual.pedidos) p.id};
      state = AsyncData(
        actual.copyWith(
          pedidos: [
            ...actual.pedidos,
            for (final p in traidos)
              if (ids.add(p.id)) p,
          ],
          hayMas: traidos.length >= tamanoPaginaPedidos,
          cargandoMas: false,
        ),
      );
      return true;
    } catch (_) {
      if (_sigueSiendo(cargando)) {
        state = AsyncData(actual.copyWith(cargandoMas: false));
      }
      return false;
    } finally {
      _enCurso = false;
    }
  }

  /// La lista sigue siendo la que empezó a cargar: ni se está refrescando,
  /// ni un refresco falló (ese error no se borra con una página vieja).
  bool _sigueSiendo(PaginaPedidos cargando) =>
      ref.mounted &&
      !state.isLoading &&
      !state.hasError &&
      identical(state.value, cargando);
}

/// La lista como la leen las pantallas: la [lectura] de
/// [listaPedidosProvider] y la [pagina], solo si es de la bodega activa y del
/// filtro actual. Mientras llega la de otra identidad u otro filtro, [pagina]
/// es `null` y la pantalla dice "cargando" (o el error): nunca muestra
/// pedidos de otro distribuidor ni de otro filtro.
({AsyncValue<PaginaPedidos> lectura, PaginaPedidos? pagina}) observarPedidos(
  WidgetRef ref,
) {
  final (:distribuidorId, :clienteId) = ref.watch(
    membresiaActivaProvider.select(
      (m) =>
          (distribuidorId: m?.distribuidorId, clienteId: m?.clienteNegocioId),
    ),
  );
  final filtro = ref.watch(filtroPedidosActualProvider);
  final lectura = ref.watch(listaPedidosProvider);
  return (
    lectura: lectura,
    pagina: lectura.valorVigente(
      (p) =>
          p.distribuidorId == distribuidorId &&
          p.clienteId == clienteId &&
          p.filtro == filtro,
    ),
  );
}
