import 'dart:async';
import 'dart:typed_data';

import 'package:app_movil/src/features/carrito/domain/comprobantes_repositorio.dart';
import 'package:app_movil/src/features/carrito/domain/credito_repositorio.dart';
import 'package:app_movil/src/features/catalogo/domain/catalogo.dart';
import 'package:app_movil/src/features/catalogo/domain/catalogo_repositorio.dart';
import 'package:app_movil/src/features/direcciones/domain/direcciones_repositorio.dart';
import 'package:app_movil/src/features/inicio/domain/pedidos_resumen_repositorio.dart';
import 'package:app_movil/src/features/notificaciones/domain/notificaciones_repositorio.dart';
import 'package:app_movil/src/features/notificaciones/domain/push.dart';
import 'package:app_movil/src/features/pagos/domain/cuenta_repositorio.dart';
import 'package:app_movil/src/features/pedidos/domain/pedidos_repositorio.dart';
import 'package:app_movil/src/features/perfil/domain/perfil_repositorio.dart';
import 'package:app_movil/src/features/usuarios_negocio/domain/usuarios_negocio_repositorio.dart';
import 'package:app_movil/src/shared/elegir_imagen.dart';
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
  String? direccionEntregaId,
  String? comprobanteRuta,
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
    String? direccionEntregaId,
    String? comprobanteRuta,
  }) {
    llamadasCrear.add((
      distribuidorId: distribuidorId,
      items: items,
      clave: claveIdempotencia,
      despacho: despacho,
      condicion: condicion,
      metodo: metodo,
      nota: nota,
      direccionEntregaId: direccionEntregaId,
      comprobanteRuta: comprobanteRuta,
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

  /// Ruta que devuelve `cambiarFoto`; también queda en [perfil].
  String rutaFotoNueva = 'u1/foto-2.jpg';
  Object? errorFoto;
  final fotosSubidas =
      <
        ({int bytes, String extension, String tipoMime, String? rutaAnterior})
      >[];
  final fotosQuitadas = <String?>[];

  @override
  Future<String> cambiarFoto({
    required Uint8List bytes,
    required String extension,
    required String tipoMime,
    String? rutaAnterior,
  }) async {
    fotosSubidas.add((
      bytes: bytes.length,
      extension: extension,
      tipoMime: tipoMime,
      rutaAnterior: rutaAnterior,
    ));
    final fallo = errorFoto;
    if (fallo != null) throw fallo;
    perfil = perfil?.copyWith(avatarRuta: rutaFotoNueva);
    return rutaFotoNueva;
  }

  @override
  Future<void> quitarFoto({String? rutaAnterior}) async {
    fotosQuitadas.add(rutaAnterior);
    final fallo = errorFoto;
    if (fallo != null) throw fallo;
    perfil = perfil?.copyWith(avatarRuta: null);
  }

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

/// Doble de [ComprobantesRepositorio]: `subir` devuelve [ruta], o lanza
/// [error] si no es null; si [respuesta] no es null, espera a que la prueba
/// lo complete. Anota cada subida.
class ComprobantesRepositorioFijo implements ComprobantesRepositorio {
  String ruta = 'd1/cn-d1/pago-1.jpg';
  Object? error;
  Completer<void>? respuesta;
  final subidas =
      <
        ({
          String distribuidorId,
          String clienteId,
          int bytes,
          String extension,
          String tipoMime,
        })
      >[];

  @override
  Future<String> subir({
    required String distribuidorId,
    required String clienteId,
    required Uint8List bytes,
    required String extension,
    required String tipoMime,
  }) async {
    subidas.add((
      distribuidorId: distribuidorId,
      clienteId: clienteId,
      bytes: bytes.length,
      extension: extension,
      tipoMime: tipoMime,
    ));
    await respuesta?.future;
    final fallo = error;
    if (fallo != null) throw fallo;
    return ruta;
  }
}

/// Doble de [ElegirImagen]: devuelve [imagen] (una imagen de 3 bytes si no
/// se cambia; `null` simula que la persona canceló) y anota de dónde se
/// pidió.
class ElegirImagenFijo {
  ImagenElegida? imagen = (
    bytes: Uint8List.fromList([1, 2, 3]),
    extension: 'jpg',
    tipoMime: 'image/jpeg',
  );
  final origenes = <OrigenImagen>[];

  Future<ImagenElegida?> call(OrigenImagen origen) async {
    origenes.add(origen);
    return imagen;
  }
}

/// Doble de [DireccionesRepositorio] sobre una lista en memoria
/// ([direcciones]). `listar` lanza [errorListar], y las escrituras
/// [errorGuardar], si no son null. Anota las escrituras en [bitacora].
class DireccionesRepositorioFijo implements DireccionesRepositorio {
  DireccionesRepositorioFijo([List<DireccionEntrega>? direcciones])
    : direcciones = [...?direcciones];

  List<DireccionEntrega> direcciones;
  Object? errorListar;
  Object? errorGuardar;
  int lecturas = 0;
  final bitacora = <String>[];

  @override
  Future<List<DireccionEntrega>> listar({
    required String distribuidorId,
    required String clienteId,
  }) async {
    lecturas++;
    final fallo = errorListar;
    if (fallo != null) throw fallo;
    return [...direcciones];
  }

  @override
  Future<DireccionEntrega> crear({
    required String distribuidorId,
    required String clienteId,
    required String etiqueta,
    required String direccion,
    String? referencia,
  }) async {
    bitacora.add('crear:$etiqueta|$direccion|${referencia ?? ''}');
    final fallo = errorGuardar;
    if (fallo != null) throw fallo;
    final nueva = DireccionEntrega(
      id: 'dir-${direcciones.length + 1}',
      distribuidorId: distribuidorId,
      clienteNegocioId: clienteId,
      etiqueta: etiqueta.trim(),
      direccion: direccion.trim(),
      referencia: (referencia ?? '').trim().isEmpty ? null : referencia!.trim(),
      creadoEn: DateTime.utc(2026, 12, 3),
    );
    direcciones.add(nueva);
    return nueva;
  }

  @override
  Future<DireccionEntrega> actualizar({
    required String id,
    required String etiqueta,
    required String direccion,
    String? referencia,
  }) async {
    bitacora.add('actualizar:$id|$etiqueta|$direccion|${referencia ?? ''}');
    final fallo = errorGuardar;
    if (fallo != null) throw fallo;
    final i = direcciones.indexWhere((d) => d.id == id);
    final cambiada = direcciones[i].copyWith(
      etiqueta: etiqueta.trim(),
      direccion: direccion.trim(),
      referencia: (referencia ?? '').trim().isEmpty ? null : referencia!.trim(),
    );
    direcciones[i] = cambiada;
    return cambiada;
  }

  @override
  Future<void> eliminar(String id) async {
    bitacora.add('eliminar:$id');
    final fallo = errorGuardar;
    if (fallo != null) throw fallo;
    direcciones.removeWhere((d) => d.id == id);
  }
}

/// Doble de [NotificacionesRepositorio] sobre una lista en memoria
/// ([notificaciones], de la más nueva a la más antigua). `recientes` lanza
/// [error] si no es null. `marcarLeidas` las marca de verdad y anota los ids
/// (`null`: todas). [llegaNueva] simula el aviso de Realtime.
class NotificacionesRepositorioFijo implements NotificacionesRepositorio {
  NotificacionesRepositorioFijo([List<Notificacion>? notificaciones])
    : notificaciones = [...?notificaciones];

  List<Notificacion> notificaciones;
  Object? error;
  int lecturas = 0;
  final marcadas = <List<String>?>[];
  final _nuevas = StreamController<void>.broadcast();

  /// Avisa, como Realtime, que llegó una notificación.
  void llegaNueva() => _nuevas.add(null);

  @override
  Future<List<Notificacion>> recientes({
    required String distribuidorId,
    int cantidad = cantidadNotificaciones,
  }) async {
    lecturas++;
    final fallo = error;
    if (fallo != null) throw fallo;
    return [...notificaciones];
  }

  @override
  Future<void> marcarLeidas({
    required String distribuidorId,
    List<String>? ids,
  }) async {
    marcadas.add(ids);
    notificaciones = [
      for (final n in notificaciones)
        n.leida || (ids != null && !ids.contains(n.id))
            ? n
            : n.copyWith(leidaEn: DateTime.utc(2026, 12, 3)),
    ];
  }

  @override
  Stream<void> nuevas({required String perfilId}) => _nuevas.stream;
}

/// Doble de [UsuariosNegocioRepositorio]: devuelve [usuarios], o lanza
/// [error] si no es null.
class UsuariosNegocioRepositorioFijo implements UsuariosNegocioRepositorio {
  UsuariosNegocioRepositorioFijo([this.usuarios = const []]);

  List<UsuarioNegocio> usuarios;
  Object? error;
  final lecturas = <String>[];

  @override
  Future<List<UsuarioNegocio>> listar({required String distribuidorId}) async {
    lecturas.add(distribuidorId);
    final fallo = error;
    if (fallo != null) throw fallo;
    return usuarios;
  }
}

/// Doble de [PushServicio]. `iniciar` devuelve [permitido] (o lanza
/// [errorIniciar]) y `token`, [tokenActual]. La prueba simula lo que hace
/// Firebase con [cambiaToken], [tocaAviso] y [llegaEnPrimerPlano].
class PushServicioFijo implements PushServicio {
  PushServicioFijo({this.permitido = true, this.tokenActual = 'tok-1'});

  bool permitido;
  String? tokenActual;
  Object? errorIniciar;
  int inicios = 0;
  int olvidos = 0;

  final _tokens = StreamController<String>.broadcast();
  final _aperturas = StreamController<AperturaPush>.broadcast();
  final _primerPlano = StreamController<void>.broadcast();

  void cambiaToken(String token) {
    tokenActual = token;
    _tokens.add(token);
  }

  void tocaAviso({String? pedidoId, String? distribuidorId}) => _aperturas.add(
    AperturaPush(pedidoId: pedidoId, distribuidorId: distribuidorId),
  );

  void llegaEnPrimerPlano() => _primerPlano.add(null);

  @override
  String plataforma = 'android';

  @override
  Future<bool> iniciar() async {
    inicios++;
    final fallo = errorIniciar;
    if (fallo != null) throw fallo;
    return permitido;
  }

  @override
  Future<String?> token() async => tokenActual;

  @override
  Stream<String> get tokensNuevos => _tokens.stream;

  @override
  Stream<AperturaPush> get aperturas => _aperturas.stream;

  @override
  Stream<void> get enPrimerPlano => _primerPlano.stream;

  @override
  Future<void> olvidarToken() async {
    olvidos++;
    tokenActual = null;
  }
}

/// Doble de [DispositivosRepositorio]: anota lo registrado y lo quitado, y
/// lanza [errorRegistrar] o [errorQuitar] si no son null.
class DispositivosRepositorioFijo implements DispositivosRepositorio {
  Object? errorRegistrar;
  Object? errorQuitar;
  final registrados = <({String token, String plataforma})>[];
  final quitados = <String>[];

  @override
  Future<void> registrar({
    required String token,
    required String plataforma,
  }) async {
    final fallo = errorRegistrar;
    if (fallo != null) throw fallo;
    registrados.add((token: token, plataforma: plataforma));
  }

  @override
  Future<void> quitar(String token) async {
    quitados.add(token);
    final fallo = errorQuitar;
    if (fallo != null) throw fallo;
  }
}
