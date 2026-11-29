import 'dart:async';

import 'package:app_movil/src/features/carrito/domain/credito_repositorio.dart';
import 'package:app_movil/src/features/catalogo/domain/catalogo.dart';
import 'package:app_movil/src/features/catalogo/domain/catalogo_repositorio.dart';
import 'package:app_movil/src/features/inicio/domain/pedidos_resumen_repositorio.dart';
import 'package:app_movil/src/features/pagos/domain/cuenta_repositorio.dart';
import 'package:app_movil/src/features/pedidos/domain/pedidos_repositorio.dart';
import 'package:app_movil/src/features/perfil/domain/perfil_repositorio.dart';
import 'package:core/core.dart';

/// Dobles de los repositorios de la zona de la bodega (catálogo y pedidos
/// del inicio). Sin dependencias de otros ayudantes de prueba: los usan
/// tanto `montarCliente` como `montarApp`.

/// Doble de [CatalogoRepositorio]: devuelve [catalogo], o lanza [error] si
/// no es null. Cuenta las cargas.
class CatalogoRepositorioFijo implements CatalogoRepositorio {
  CatalogoRepositorioFijo(this.catalogo);

  Catalogo catalogo;
  Object? error;
  int cargas = 0;

  /// Si no es null, la carga siguiente espera a que la prueba lo complete.
  Completer<Catalogo>? respuesta;

  @override
  Future<Catalogo> cargar({
    required String distribuidorId,
    required bool esCliente,
    required String? clienteNegocioId,
  }) async {
    cargas++;
    final pendiente = respuesta;
    if (pendiente != null) return pendiente.future;
    final fallo = error;
    if (fallo != null) throw fallo;
    return catalogo;
  }
}

/// Doble de [CatalogoRepositorio]: un catálogo vacío del distribuidor que se
/// pida.
class CatalogoRepositorioVacio implements CatalogoRepositorio {
  @override
  Future<Catalogo> cargar({
    required String distribuidorId,
    required bool esCliente,
    required String? clienteNegocioId,
  }) async => Catalogo(
    distribuidorId: distribuidorId,
    clienteNegocioId: clienteNegocioId,
    categorias: const [],
    productos: const [],
    preciosLista: const {},
  );
}

/// Doble de [PedidosResumenRepositorio]: devuelve [pedidos] como los
/// recientes y [ultimoFijo] como el último pedido (si es null, el más reciente
/// de [pedidos]); o lanza [error] si no es null. Anota cada lectura.
class PedidosResumenRepositorioFijo implements PedidosResumenRepositorio {
  PedidosResumenRepositorioFijo([this.pedidos = const []]);

  List<Pedido> pedidos;

  /// Último pedido, aunque no esté entre los recientes (más de 90 días).
  Pedido? ultimoFijo;
  Object? error;
  final lecturas =
      <({String distribuidorId, String clienteId, DateTime desde})>[];
  final lecturasUltimo = <({String distribuidorId, String clienteId})>[];

  @override
  Future<List<Pedido>> recientes({
    required String distribuidorId,
    required String clienteId,
    required DateTime desde,
  }) async {
    lecturas.add((
      distribuidorId: distribuidorId,
      clienteId: clienteId,
      desde: desde,
    ));
    final fallo = error;
    if (fallo != null) throw fallo;
    return pedidos;
  }

  @override
  Future<Pedido?> ultimo({
    required String distribuidorId,
    required String clienteId,
  }) async {
    lecturasUltimo.add((distribuidorId: distribuidorId, clienteId: clienteId));
    final fallo = error;
    if (fallo != null) throw fallo;
    if (ultimoFijo case final fijo?) return fijo;
    final porFecha = [...pedidos]
      ..sort((a, b) => b.creadoEn.compareTo(a.creadoEn));
    return porFecha.firstOrNull;
  }
}

/// Doble de [CreditoRepositorio]: devuelve [deudaCentimos], o lanza [error]
/// si no es null. Anota cada lectura.
class CreditoRepositorioFijo implements CreditoRepositorio {
  CreditoRepositorioFijo([this.deudaCentimos = 0]);

  int deudaCentimos;
  Object? error;
  final lecturas = <({String distribuidorId, String clienteId})>[];

  @override
  Future<int> deuda({
    required String distribuidorId,
    required String clienteId,
  }) async {
    lecturas.add((distribuidorId: distribuidorId, clienteId: clienteId));
    final fallo = error;
    if (fallo != null) throw fallo;
    return deudaCentimos;
  }
}

/// Lo que recibió `crear` en una llamada.
typedef LlamadaCrear = ({
  String distribuidorId,
  List<ItemPedido> items,
  String clave,
  DespachoPedido despacho,
  CondicionPago condicion,
  MetodoPago metodo,
  String? nota,
});

/// Lo que recibió `listar` en una llamada.
typedef LlamadaListar = ({
  String distribuidorId,
  String clienteId,
  Set<EstadoPedido>? estados,
  int desde,
  int cantidad,
});

/// Doble de [PedidosRepositorio]. `crear` devuelve [idCreado]; si [errorCrear]
/// no es null lo lanza; si [respuestaCrear] no es null, queda pendiente hasta
/// que la prueba lo complete. `idPorClave` devuelve [idExistente] o lanza
/// [errorIdPorClave]. `porId` devuelve [pedido] o lanza [errorPorId]. `listar`
/// devuelve la página pedida de [listado] o lanza [errorListar]. `cancelar`
/// lanza [errorCancelar] si no es null. Anota cada llamada.
class PedidosRepositorioFijo implements PedidosRepositorio {
  PedidosRepositorioFijo({this.pedido});

  String idCreado = 'ped-1';
  Object? errorCrear;
  Completer<String>? respuestaCrear;
  String? idExistente;
  Object? errorIdPorClave;

  /// Si no es null, `idPorClave` espera a que la prueba lo complete.
  Completer<void>? respuestaIdPorClave;
  Pedido? pedido;
  Object? errorPorId;

  /// Lo que hay en la base para `listar`, del más reciente al más antiguo;
  /// `listar` filtra por estados y pagina sobre esta lista como lo haría la
  /// consulta real.
  List<Pedido> listado = [];
  Object? errorListar;

  /// Si no es null, `listar` espera a que la prueba lo complete.
  Completer<void>? respuestaListar;
  Object? errorCancelar;

  /// Si no es null, `cancelar` espera a que la prueba lo complete.
  Completer<void>? respuestaCancelar;

  final llamadasListar = <LlamadaListar>[];
  final llamadasCancelar = <({String pedidoId, String motivo})>[];
  final llamadasCrear = <LlamadaCrear>[];
  final llamadasIdPorClave =
      <({String distribuidorId, String clienteId, String clave})>[];
  final llamadasPorId =
      <({String distribuidorId, String clienteId, String id})>[];

  @override
  Future<String> crear({
    required String distribuidorId,
    required List<ItemPedido> items,
    required String claveIdempotencia,
    required DespachoPedido despacho,
    required CondicionPago condicion,
    required MetodoPago metodo,
    String? nota,
  }) {
    llamadasCrear.add((
      distribuidorId: distribuidorId,
      items: items,
      clave: claveIdempotencia,
      despacho: despacho,
      condicion: condicion,
      metodo: metodo,
      nota: nota,
    ));
    final pendiente = respuestaCrear;
    if (pendiente != null) return pendiente.future;
    final fallo = errorCrear;
    if (fallo != null) return Future.error(fallo);
    return Future.value(idCreado);
  }

  @override
  Future<String?> idPorClave({
    required String distribuidorId,
    required String clienteId,
    required String claveIdempotencia,
  }) async {
    llamadasIdPorClave.add((
      distribuidorId: distribuidorId,
      clienteId: clienteId,
      clave: claveIdempotencia,
    ));
    await respuestaIdPorClave?.future;
    final fallo = errorIdPorClave;
    if (fallo != null) throw fallo;
    return idExistente;
  }

  @override
  Future<Pedido?> porId({
    required String distribuidorId,
    required String clienteId,
    required String id,
  }) async {
    llamadasPorId.add((
      distribuidorId: distribuidorId,
      clienteId: clienteId,
      id: id,
    ));
    final fallo = errorPorId;
    if (fallo != null) throw fallo;
    return pedido;
  }

  @override
  Future<List<Pedido>> listar({
    required String distribuidorId,
    required String clienteId,
    Set<EstadoPedido>? estados,
    required int desde,
    int cantidad = tamanoPaginaPedidos,
  }) async {
    llamadasListar.add((
      distribuidorId: distribuidorId,
      clienteId: clienteId,
      estados: estados,
      desde: desde,
      cantidad: cantidad,
    ));
    await respuestaListar?.future;
    final fallo = errorListar;
    if (fallo != null) throw fallo;
    final filtrados = [
      for (final p in listado)
        if (estados == null || estados.contains(p.estado)) p,
    ];
    return filtrados.skip(desde).take(cantidad).toList();
  }

  @override
  Future<void> cancelar({
    required String pedidoId,
    required String motivo,
  }) async {
    llamadasCancelar.add((pedidoId: pedidoId, motivo: motivo));
    await respuestaCancelar?.future;
    final fallo = errorCancelar;
    if (fallo != null) throw fallo;
  }
}

/// Lo que recibió `completarDatos` en una llamada.
typedef LlamadaCompletarDatos = ({
  String distribuidorId,
  String? documento,
  String? direccion,
  String? referencia,
  String? telefono,
});

/// Doble de [PerfilRepositorio]. `cifrasDesde` devuelve [pedidos] y
/// [compradoCentimos], o lanza [errorCifras]; si [respuestaCifras] no es
/// null, queda pendiente hasta que la prueba lo complete. `miPerfil`
/// devuelve [perfil] o lanza [errorPerfil]. `guardarNombre` y
/// `completarDatos` lanzan [errorGuardarNombre] y [errorCompletar] si no son
/// null; si [respuestaGuardar] no es null, `completarDatos` espera a que la
/// prueba lo complete. Anota cada llamada, y el orden entre las de escritura
/// en [bitacora].
class PerfilRepositorioFijo implements PerfilRepositorio {
  PerfilRepositorioFijo({
    this.pedidos = 0,
    this.compradoCentimos = 0,
    this.perfil,
  });

  int pedidos;
  int compradoCentimos;
  Perfil? perfil;
  Object? errorCifras;
  Object? errorPerfil;
  Object? errorGuardarNombre;
  Object? errorCompletar;
  Completer<void>? respuestaCifras;
  Completer<void>? respuestaGuardar;

  final lecturasCifras =
      <({String distribuidorId, String clienteId, DateTime desde})>[];
  int lecturasPerfil = 0;
  final nombresGuardados = <String>[];
  final llamadasCompletar = <LlamadaCompletarDatos>[];
  final bitacora = <String>[];

  @override
  Future<({int pedidos, int compradoCentimos})> cifrasDesde({
    required String distribuidorId,
    required String clienteId,
    required DateTime desde,
  }) async {
    lecturasCifras.add((
      distribuidorId: distribuidorId,
      clienteId: clienteId,
      desde: desde,
    ));
    await respuestaCifras?.future;
    final fallo = errorCifras;
    if (fallo != null) throw fallo;
    return (pedidos: pedidos, compradoCentimos: compradoCentimos);
  }

  @override
  Future<Perfil?> miPerfil() async {
    lecturasPerfil++;
    final fallo = errorPerfil;
    if (fallo != null) throw fallo;
    return perfil;
  }

  @override
  Future<void> guardarNombre(String nombre) async {
    bitacora.add('guardarNombre');
    nombresGuardados.add(nombre);
    final fallo = errorGuardarNombre;
    if (fallo != null) throw fallo;
  }

  @override
  Future<void> completarDatos({
    required String distribuidorId,
    String? documento,
    String? direccion,
    String? referencia,
    String? telefono,
  }) async {
    bitacora.add('completarDatos');
    llamadasCompletar.add((
      distribuidorId: distribuidorId,
      documento: documento,
      direccion: direccion,
      referencia: referencia,
      telefono: telefono,
    ));
    await respuestaGuardar?.future;
    final fallo = errorCompletar;
    if (fallo != null) throw fallo;
  }
}

/// Doble de [CuentaRepositorio]. `pedidosConSaldo` devuelve [pedidos] o lanza
/// [errorPedidos]; si [respuestaPedidos] no es null, queda pendiente hasta que
/// la prueba lo complete. `pagos` devuelve la página pedida de [pagosGuardados]
/// (del más reciente al más antiguo) o lanza [errorPagos]; si
/// [respuestaPagos] no es null, espera a que la prueba lo complete.
/// `pagosDePedido` devuelve los de [pagosGuardados] de ese pedido, del más
/// antiguo al más reciente, o lanza [errorPagosDePedido]. Anota cada llamada.
class CuentaRepositorioFijo implements CuentaRepositorio {
  CuentaRepositorioFijo({
    this.pedidos = const [],
    this.pagosGuardados = const [],
  });

  List<Pedido> pedidos;
  List<PagoRecibido> pagosGuardados;
  Object? errorPedidos;
  Object? errorPagos;
  Object? errorPagosDePedido;
  Completer<void>? respuestaPedidos;
  Completer<void>? respuestaPagos;

  final llamadasPedidos = <({String distribuidorId, String clienteId})>[];
  final llamadasPagos =
      <({String distribuidorId, String clienteId, int desde, int cantidad})>[];
  final llamadasPagosDePedido = <({String distribuidorId, String pedidoId})>[];

  @override
  Future<List<Pedido>> pedidosConSaldo({
    required String distribuidorId,
    required String clienteId,
  }) async {
    llamadasPedidos.add((distribuidorId: distribuidorId, clienteId: clienteId));
    await respuestaPedidos?.future;
    final fallo = errorPedidos;
    if (fallo != null) throw fallo;
    return pedidos;
  }

  @override
  Future<List<PagoRecibido>> pagos({
    required String distribuidorId,
    required String clienteId,
    required int desde,
    int cantidad = tamanoPaginaPagos,
  }) async {
    llamadasPagos.add((
      distribuidorId: distribuidorId,
      clienteId: clienteId,
      desde: desde,
      cantidad: cantidad,
    ));
    await respuestaPagos?.future;
    final fallo = errorPagos;
    if (fallo != null) throw fallo;
    return pagosGuardados.skip(desde).take(cantidad).toList();
  }

  @override
  Future<List<Pago>> pagosDePedido({
    required String distribuidorId,
    required String pedidoId,
  }) async {
    llamadasPagosDePedido.add((
      distribuidorId: distribuidorId,
      pedidoId: pedidoId,
    ));
    final fallo = errorPagosDePedido;
    if (fallo != null) throw fallo;
    return [
      for (final p in pagosGuardados.reversed)
        if (p.pago.pedidoId == pedidoId) p.pago,
    ];
  }
}
