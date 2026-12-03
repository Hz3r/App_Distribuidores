import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../clientes/domain/cuenta_cliente.dart';
import '../../clientes/domain/resumen_clientes.dart';
import '../../clientes/presentation/clientes_providers.dart';
import '../../productos/presentation/catalogo_providers.dart';
import '../../sesion/presentation/control_acceso.dart';
import '../data/avisos_pedidos_supabase.dart';
import '../data/pedidos_repositorio_supabase.dart';
import '../domain/comprobantes.dart';
import '../domain/flujo_pedido.dart';
import '../domain/pedidos_en_vivo.dart';
import '../domain/pedidos_repositorio.dart';

part 'pedidos_providers.g.dart';

/// Repositorio inyectable; las pruebas lo reemplazan con un doble. Único
/// lugar de `presentation` que construye la implementación de `data`.
@Riverpod(keepAlive: true)
PedidosRepositorio pedidosRepositorio(Ref ref) =>
    PedidosRepositorioSupabase(supabase);

/// Escucha en vivo de los pedidos; las pruebas la reemplazan con un doble.
@Riverpod(keepAlive: true)
AvisosPedidos avisosPedidos(Ref ref) => AvisosPedidosSupabase(supabase);

/// Pedidos que se piden por tanda.
const tamanoPaginaPedidos = 50;

/// Distribuidor activo, sin reaccionar a cambios de sus datos (por ejemplo,
/// al guardar la configuración no hace falta volver a leer los pedidos).
String? _distribuidorId(Ref ref) =>
    ref.watch(membresiaActivaProvider.select((m) => m?.distribuidorId));

/// Cuántos pedidos hay en cada etapa.
@riverpod
Future<Map<GrupoPedidos, int>> conteoPedidos(Ref ref) async {
  final distribuidorId = _distribuidorId(ref);
  if (distribuidorId == null) return const {};
  return ref.watch(pedidosRepositorioProvider).contarPorGrupo(distribuidorId);
}

/// Pedidos ya cargados de una etapa y si quedan más.
class ListaPedidos {
  const ListaPedidos(
    this.pedidos, {
    required this.hayMas,
    this.cargandoMas = false,
    this.falloAlCargarMas = false,
  });

  static const vacia = ListaPedidos([], hayMas: false);

  final List<Pedido> pedidos;
  final bool hayMas;
  final bool cargandoMas;
  final bool falloAlCargarMas;
}

/// Pedidos de la etapa [grupo] que coinciden con [busqueda], por tandas de
/// [tamanoPaginaPedidos], del más nuevo al más antiguo. Al volver a leerse
/// (por un cambio en vivo o una acción) trae tantos como ya se veían.
@riverpod
class PaginasPedidos extends _$PaginasPedidos {
  /// Cuántos pedidos pedir al reconstruirse. Riverpod conserva la instancia
  /// entre reconstrucciones, así que "Cargar más" no se pierde al refrescar.
  int _cantidad = tamanoPaginaPedidos;
  BusquedaPedidos? _filtro;

  @override
  Future<ListaPedidos> build(GrupoPedidos grupo, String busqueda) async {
    final distribuidorId = _distribuidorId(ref);
    if (distribuidorId == null) return ListaPedidos.vacia;
    final nombres = busqueda.trim().isEmpty
        ? const <String, String>{}
        : {
            for (final c in await ref.watch(clientesProvider.future))
              c.id: c.nombreNegocio,
          };
    _filtro = busquedaDesde(busqueda, nombres);
    final pagina = await ref
        .watch(pedidosRepositorioProvider)
        .listarPagina(
          distribuidorId,
          grupo: grupo,
          desde: 0,
          cantidad: _cantidad,
          busqueda: _filtro,
        );
    return ListaPedidos(pagina.pedidos, hayMas: pagina.hayMas);
  }

  /// Trae la siguiente tanda y la suma a la lista.
  Future<void> cargarMas() async {
    final actual = state.value;
    final distribuidorId = ref.read(membresiaActivaProvider)?.distribuidorId;
    if (actual == null ||
        !actual.hayMas ||
        actual.cargandoMas ||
        distribuidorId == null) {
      return;
    }
    state = AsyncData(
      ListaPedidos(actual.pedidos, hayMas: true, cargandoMas: true),
    );
    try {
      final pagina = await ref
          .read(pedidosRepositorioProvider)
          .listarPagina(
            distribuidorId,
            grupo: grupo,
            desde: actual.pedidos.length,
            cantidad: tamanoPaginaPedidos,
            busqueda: _filtro,
          );
      if (!ref.mounted) return;
      // Si entraron pedidos nuevos mientras tanto, la tanda puede repetir
      // alguno que ya se ve.
      final vistos = {for (final p in actual.pedidos) p.id};
      final todos = [
        ...actual.pedidos,
        for (final p in pagina.pedidos)
          if (!vistos.contains(p.id)) p,
      ];
      _cantidad = todos.length;
      state = AsyncData(ListaPedidos(todos, hayMas: pagina.hayMas));
    } catch (_) {
      if (!ref.mounted) return;
      state = AsyncData(
        ListaPedidos(actual.pedidos, hayMas: true, falloAlCargarMas: true),
      );
    }
  }
}

/// Un pedido con sus líneas y eventos, para el detalle.
@riverpod
Future<Pedido?> detallePedido(Ref ref, String pedidoId) {
  return ref.watch(pedidosRepositorioProvider).leerPedido(pedidoId);
}

/// Pedido que hay que abrir al llegar a Pedidos, y en qué etapa está.
class PedidoParaAbrir {
  const PedidoParaAbrir(this.id, this.grupo);

  final String id;
  final GrupoPedidos grupo;
}

/// Pedido que hay que abrir al llegar a la pantalla Pedidos (por ejemplo,
/// desde el aviso de un pedido nuevo o desde la ficha de un cliente).
@Riverpod(keepAlive: true)
class PedidoPorAbrir extends _$PedidoPorAbrir {
  @override
  PedidoParaAbrir? build() => null;

  void abrir(
    String pedidoId, {
    GrupoPedidos grupo = GrupoPedidos.porConfirmar,
  }) => state = PedidoParaAbrir(pedidoId, grupo);

  /// Devuelve el pedido pendiente de abrir y lo olvida.
  PedidoParaAbrir? tomar() {
    final pedido = state;
    if (pedido != null) state = null;
    return pedido;
  }
}

/// Texto que hay que buscar al llegar a la pantalla Pedidos (por ejemplo,
/// el nombre de un cliente desde su ficha, para ver todos sus pedidos).
@Riverpod(keepAlive: true)
class BusquedaPorAbrir extends _$BusquedaPorAbrir {
  @override
  String? build() => null;

  void buscar(String texto) => state = texto;

  /// Devuelve la búsqueda pendiente y la olvida.
  String? tomar() {
    final texto = state;
    if (texto != null) state = null;
    return texto;
  }
}

/// Lo que debe cada cliente del distribuidor activo (solo los que deben).
@riverpod
Future<Map<String, DeudaCliente>> deudasClientes(Ref ref) async {
  final distribuidorId = _distribuidorId(ref);
  if (distribuidorId == null) return const {};
  final ahora = ref.watch(relojProvider)();
  final pedidos = await ref
      .watch(pedidosRepositorioProvider)
      .listarConSaldo(distribuidorId);
  return deudasPorCliente(pedidos, ahora);
}

/// Pedidos (sin líneas) con los que se arma el resumen de Clientes: último
/// pedido, compras del año e indicadores.
@riverpod
Future<List<Pedido>> pedidosParaClientes(Ref ref) async {
  final distribuidorId = _distribuidorId(ref);
  if (distribuidorId == null) return const [];
  final ahora = ref.watch(relojProvider)();
  return ref
      .watch(pedidosRepositorioProvider)
      .listarPedidosDesde(distribuidorId, inicioDelResumenClientes(ahora));
}

/// Todos los pedidos de un cliente, para su ficha.
@riverpod
Future<List<Pedido>> pedidosDeCliente(Ref ref, String clienteId) {
  return ref
      .watch(pedidosRepositorioProvider)
      .listarPedidosDeCliente(clienteId);
}

/// Los pagos más recientes de un cliente, para su ficha.
@riverpod
Future<List<Pago>> pagosDeCliente(Ref ref, String clienteId) {
  return ref.watch(pedidosRepositorioProvider).listarPagosDeCliente(clienteId);
}

/// Escucha en vivo los pedidos del distribuidor activo mientras haya
/// sesión: refresca lo que cambió y guarda el último pedido nuevo que llegó
/// de otra persona, para avisarlo.
@Riverpod(keepAlive: true)
class PedidosEnVivo extends _$PedidosEnVivo {
  /// Espera antes de volver a conectar cuando se corta.
  static const esperaReconexion = Duration(seconds: 5);

  Timer? _reconexion;

  /// Hubo un corte desde la última vez que estuvo conectada. Sobrevive a
  /// las reconstrucciones (Riverpod conserva la instancia del notifier).
  bool _huboCorte = false;

  @override
  EstadoEnVivo build() {
    final activa = ref.watch(
      membresiaActivaProvider.select(
        (m) => m == null ? null : (m.distribuidorId, m.perfilId),
      ),
    );
    ref.onDispose(() {
      _reconexion?.cancel();
      _reconexion = null;
    });
    if (activa == null) return EstadoEnVivo.inactivo;
    final (distribuidorId, perfilId) = activa;
    final suscripcion = ref
        .watch(avisosPedidosProvider)
        .escuchar(distribuidorId)
        .listen(
          (evento) => _alEvento(evento, perfilId),
          onError: (Object _) => _alCortarse(),
        );
    ref.onDispose(suscripcion.cancel);
    return const EstadoEnVivo(conexion: ConexionPedidos.conectando);
  }

  /// Marca el corte y programa un nuevo intento: reconstruirse cierra el
  /// canal y abre otro.
  void _alCortarse() {
    _huboCorte = true;
    state = state.copyWith(conexion: ConexionPedidos.desconectada);
    _reconexion ??= Timer(esperaReconexion, () {
      _reconexion = null;
      ref.invalidateSelf();
    });
  }

  void _alEvento(EventoEnVivo evento, String perfilId) {
    final acciones = ref.read(accionesPedidosProvider);
    switch (evento) {
      case ConexionEnVivo(conectada: false):
        _alCortarse();
      case ConexionEnVivo(conectada: true):
        _reconexion?.cancel();
        _reconexion = null;
        state = state.copyWith(conexion: ConexionPedidos.conectada);
        // Mientras estuvo cortada pudo haber cambios que no llegaron.
        if (_huboCorte) {
          _huboCorte = false;
          acciones.refrescar(conDisponibilidad: true);
        }
      case PedidoNuevo():
        acciones.refrescar(conDisponibilidad: true);
        // El que registró esta misma persona ya lo está viendo.
        if (evento.creadoPor != perfilId) {
          state = state.copyWith(ultimoNuevo: evento);
        }
      case PedidoCambiado(:final id):
        acciones.refrescar(pedidoId: id, conDisponibilidad: true);
      case ComprobanteCambiado(:final pedidoId):
        // Aprobarlo también cambia el pedido, pero eso llega aparte como
        // `PedidoCambiado`.
        acciones.refrescarComprobantes(pedidoId);
    }
  }
}

/// Pagos de un pedido.
@riverpod
Future<List<Pago>> pagosDePedido(Ref ref, String pedidoId) {
  return ref.watch(pedidosRepositorioProvider).listarPagos(pedidoId);
}

/// Comprobantes de pago que esperan revisión, del más antiguo al más nuevo.
@riverpod
Future<List<ComprobantePorRevisar>> comprobantesPendientes(Ref ref) async {
  final distribuidorId = _distribuidorId(ref);
  if (distribuidorId == null) return const [];
  return ref
      .watch(pedidosRepositorioProvider)
      .listarComprobantesPendientes(distribuidorId);
}

/// Ids de los pedidos que tienen un comprobante esperando revisión.
@riverpod
Set<String> pedidosConComprobante(Ref ref) {
  final pendientes = ref.watch(comprobantesPendientesProvider).value;
  return {
    for (final p in pendientes ?? const <ComprobantePorRevisar>[])
      p.comprobante.pedidoId,
  };
}

/// Comprobantes que la bodega envió por un pedido: el que espera revisión
/// primero.
@riverpod
Future<List<ComprobantePago>> comprobantesDePedido(
  Ref ref,
  String pedidoId,
) async {
  final comprobantes = await ref
      .watch(pedidosRepositorioProvider)
      .listarComprobantes(pedidoId);
  return ordenarComprobantes(comprobantes);
}

/// Dirección temporal de la foto de un comprobante.
@riverpod
Future<String> urlComprobante(Ref ref, String imagenRuta) {
  return ref.watch(pedidosRepositorioProvider).urlComprobante(imagenRuta);
}

/// Escrituras de pedidos y pagos. Cada una vuelve a leer lo que cambió.
/// Lanzan [ErrorPedidos]; la pantalla lo convierte en mensaje con
/// [mensajeDePedidos].
///
/// `keepAlive`: las pantallas lo leen sin escucharlo y sus métodos siguen
/// usando el `ref` después de esperar a la red.
@Riverpod(keepAlive: true)
AccionesPedidos accionesPedidos(Ref ref) => AccionesPedidos(ref);

class AccionesPedidos {
  AccionesPedidos(this._ref);

  final Ref _ref;

  PedidosRepositorio get _repositorio => _ref.read(pedidosRepositorioProvider);

  /// Vuelve a leer las listas y los conteos y, si se indica, el detalle de
  /// [pedidoId] y la disponibilidad de productos (los pedidos la reservan).
  void refrescar({String? pedidoId, bool conDisponibilidad = false}) {
    _ref
      ..invalidate(paginasPedidosProvider)
      ..invalidate(conteoPedidosProvider)
      // Cobros, pedidos nuevos y cancelaciones cambian lo que deben.
      ..invalidate(deudasClientesProvider)
      ..invalidate(pedidosParaClientesProvider)
      ..invalidate(pedidosDeClienteProvider)
      ..invalidate(pagosDeClienteProvider);
    if (pedidoId != null) _ref.invalidate(detallePedidoProvider(pedidoId));
    if (conDisponibilidad) _ref.invalidate(productosProvider);
    // "Actualizar" (sin pedido) también vuelve a leer lo que hay por revisar.
    if (pedidoId == null) _ref.invalidate(comprobantesPendientesProvider);
  }

  /// Vuelve a leer los comprobantes por revisar y los de [pedidoId].
  void refrescarComprobantes(String pedidoId) {
    _ref
      ..invalidate(comprobantesPendientesProvider)
      ..invalidate(comprobantesDePedidoProvider(pedidoId));
  }

  /// Toma un pedido a nombre de un cliente. Devuelve el id del pedido.
  Future<String> crearPedido(NuevoPedido pedido) async {
    final membresia = _ref.read(membresiaActivaProvider);
    if (membresia == null) {
      throw const ErrorPedidos(MotivoErrorPedidos.sinPermiso);
    }
    final id = await _repositorio.crearPedido(membresia.distribuidorId, pedido);
    // El pedido reserva disponibilidad.
    refrescar(pedidoId: id, conDisponibilidad: true);
    return id;
  }

  Future<void> cambiarEstado(
    Pedido pedido,
    EstadoPedido estado, {
    String? nota,
  }) async {
    try {
      await _repositorio.cambiarEstado(pedido.id, estado, nota: nota);
    } finally {
      // Si falló porque otro ya lo movió, la lista en pantalla estaba vieja.
      // Entregar y cancelar mueven la disponibilidad.
      refrescar(pedidoId: pedido.id, conDisponibilidad: true);
    }
  }

  Future<void> registrarPago({
    required Pedido pedido,
    required int montoCentimos,
    required MetodoPago metodo,
    String? referencia,
  }) async {
    try {
      await _repositorio.registrarPago(
        pedidoId: pedido.id,
        montoCentimos: montoCentimos,
        metodo: metodo,
        referencia: referencia,
      );
    } finally {
      refrescar(pedidoId: pedido.id);
      _ref.invalidate(pagosDePedidoProvider(pedido.id));
    }
  }

  Future<void> anularPago(Pago pago, String motivo) async {
    try {
      await _repositorio.anularPago(pago.id, motivo);
    } finally {
      refrescar(pedidoId: pago.pedidoId);
      _ref.invalidate(pagosDePedidoProvider(pago.pedidoId));
    }
  }

  /// Confirma el pago que avisó la bodega: queda registrado y baja el saldo.
  Future<void> aprobarComprobante(
    ComprobantePago comprobante, {
    int? montoCentimos,
  }) async {
    try {
      await _repositorio.aprobarComprobante(
        comprobante.id,
        montoCentimos: montoCentimos,
      );
    } finally {
      // Si falló porque otro ya lo revisó, lo que se veía estaba viejo.
      refrescar(pedidoId: comprobante.pedidoId);
      _ref.invalidate(pagosDePedidoProvider(comprobante.pedidoId));
      refrescarComprobantes(comprobante.pedidoId);
    }
  }

  Future<void> rechazarComprobante(
    ComprobantePago comprobante,
    String motivo,
  ) async {
    try {
      await _repositorio.rechazarComprobante(comprobante.id, motivo);
    } finally {
      refrescarComprobantes(comprobante.pedidoId);
    }
  }
}

/// Mensaje al fallar la revisión de un comprobante: lo propio de los
/// comprobantes y, para lo demás, [mensajeDePedidos].
String mensajeDeComprobante(Object error) {
  final motivo = error is ErrorPedidos ? error.motivo : null;
  return switch (motivo) {
    MotivoErrorPedidos.noEncontrado =>
      'Ese comprobante ya no está disponible. Actualiza la lista.',
    MotivoErrorPedidos.estadoNoPermite =>
      'Este comprobante ya fue revisado o el pedido ya no admite cobros. '
          'Actualiza para ver cómo quedó.',
    MotivoErrorPedidos.datoInvalido =>
      'El monto es mayor a lo que falta cobrar del pedido. Corrígelo e '
          'inténtalo de nuevo.',
    _ => mensajeDePedidos(error),
  };
}

/// Mensaje para la persona según por qué falló la operación.
String mensajeDePedidos(Object error) {
  final motivo = error is ErrorPedidos
      ? error.motivo
      : MotivoErrorPedidos.desconocido;
  final detalle = error is ErrorPedidos ? error.detalle : null;
  return switch (motivo) {
    MotivoErrorPedidos.sinPermiso =>
      'Tu cuenta no puede hacer este cambio. Pídeselo al administrador.',
    MotivoErrorPedidos.noEncontrado =>
      'Ese pedido ya no está disponible. Actualiza la lista.',
    MotivoErrorPedidos.sinDisponibilidad =>
      detalle == null || detalle.isEmpty
          ? 'No hay disponibilidad suficiente de un producto.'
          : 'No hay disponibilidad suficiente. $detalle',
    MotivoErrorPedidos.noPuedePedir =>
      'No se pueden registrar pedidos: tu cuenta está suspendida o el '
          'cliente está inactivo.',
    MotivoErrorPedidos.credito =>
      'Este pedido no puede ir a crédito: el cliente no lo tiene '
          'habilitado, supera su tope, tiene una deuda vencida o lleva un '
          'producto que solo se vende al contado.',
    MotivoErrorPedidos.estadoNoPermite =>
      'El pedido cambió y ya no admite esta acción. Si quieres cancelarlo, '
          'primero anula sus pagos.',
    MotivoErrorPedidos.datoInvalido =>
      'Hay un dato que no es válido. Revísalo e inténtalo de nuevo.',
    MotivoErrorPedidos.desconocido =>
      'No pudimos guardar. Revisa tu conexión e inténtalo de nuevo.',
  };
}
