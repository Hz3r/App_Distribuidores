import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../carrito/domain/lineas_carrito.dart';
import '../../carrito/domain/opciones_pedido.dart';
import '../../carrito/presentation/carrito_providers.dart';
import '../../catalogo/domain/catalogo.dart';
import '../../catalogo/presentation/catalogo_providers.dart';
import '../../direcciones/presentation/direcciones_providers.dart';
import '../../inicio/presentation/inicio_providers.dart';
import '../../pagos/presentation/cuenta_providers.dart';
import '../../sesion/presentation/sesion_activa.dart';
import '../domain/clave_idempotencia.dart';
import '../domain/fallo_envio.dart';
import 'pedidos_providers.dart';

part 'envio_pedido.g.dart';

/// En qué va el envío del pedido.
class EstadoEnvio {
  const EstadoEnvio({
    this.enviando = false,
    this.porComprobar = false,
    this.aviso,
  });

  /// Hay una llamada en curso: no se puede confirmar otra vez.
  final bool enviando;

  /// No se pudo saber si el pedido se creó: el carrito sigue bloqueado hasta
  /// poder comprobarlo.
  final bool porComprobar;

  /// Qué pasó con el último intento, para decírselo a la persona; `null` si
  /// no hay nada que decir.
  final String? aviso;
}

/// Un pedido que existe: su [id] y si [eraPendiente], es decir, si es el de
/// un intento anterior que se descubrió al confirmar un carrito ya editado
/// (los cambios hechos después no se incluyeron).
typedef PedidoCreado = ({String id, bool eraPendiente});

const _avisoProductos = 'Algunos productos cambiaron. Revisa tu carrito.';
const _avisoSinComprobar = 'No pudimos comprobar si tu pedido se envió.';
const _avisoTardo =
    'Tu pedido tardó demasiado en responder. Comprueba de nuevo en unos '
    'segundos.';

/// Cuánto espera el envío a la relectura del catálogo, a `crear_pedido` y a
/// la búsqueda por clave antes de darlas por perdidas.
const tiempoEsperaEnvioPorDefecto = Duration(seconds: 20);

/// Tiempo de espera del envío; las pruebas lo reemplazan por uno corto.
@Riverpod(keepAlive: true)
Duration tiempoEsperaEnvio(Ref ref) => tiempoEsperaEnvioPorDefecto;

/// Envía el carrito como pedido con `crear_pedido`, sin crear nunca dos:
/// ignora una confirmación mientras hay otra en curso, reutiliza la clave de
/// idempotencia en los reintentos y, si no sabe si el pedido llegó, lo busca
/// por su clave antes de dejar editar el carrito.
///
/// Límite conocido: `.timeout` no cancela la petición. Si `crear_pedido`
/// llega a la base después de la última búsqueda por clave, la app no puede
/// detectarlo; cerrar esa ventana exige un cambio en la base de datos. Se
/// acepta: la ventana es pequeña y el carrito queda bloqueado mientras no se
/// sabe (ver [_clavePendiente]).
///
/// Se reinicia al cambiar la membresía activa. Todo lo que ocurre después de
/// un `await` comprueba que no haya habido un reinicio (la [_generacion]
/// sigue siendo la misma, aunque se haya vuelto a la misma membresía) y que
/// la membresía siga siendo la misma; si no, no toca el estado ni el carrito.
@Riverpod(keepAlive: true)
class EnvioPedido extends _$EnvioPedido {
  /// Clave del intento de compra en curso y la huella del contenido con que
  /// se creó. `null` hasta el primer envío y tras un éxito.
  String? _clave;
  String? _huella;

  /// Clave de un envío cuyo resultado no se pudo descartar: la búsqueda por
  /// clave no lo encontró (la petición pudo seguir en camino) o no se pudo
  /// hacer. Antes de usar otra clave se vuelve a buscar. Se limpia en el
  /// éxito, ante un rechazo definitivo de la base para esa clave y al
  /// reiniciar.
  String? _clavePendiente;

  /// Cuenta los reinicios de [build]: una continuación de antes de un
  /// reinicio no vale aunque la membresía haya vuelto a ser la misma.
  int _generacion = 0;

  @override
  EstadoEnvio build() {
    ref.watch(membresiaActivaProvider.select((m) => m?.id));
    _generacion++;
    // Cada cambio de membresía cuenta al instante, aunque el provider
    // todavía no se haya reconstruido (A→B→A sin que nadie lo lea).
    ref.listen(
      membresiaActivaProvider.select((m) => m?.id),
      (_, _) => _generacion++,
    );
    _clave = null;
    _huella = null;
    _clavePendiente = null;
    return const EstadoEnvio();
  }

  /// Nada se reinició desde que empezó la operación [generacion] con la
  /// membresía [idMembresia].
  bool _sigueVigente(int generacion, String idMembresia) {
    return _generacion == generacion &&
        ref.read(membresiaActivaProvider)?.id == idMembresia;
  }

  /// Quita el aviso de la pantalla.
  void descartarAviso() {
    if (state.aviso == null) return;
    state = EstadoEnvio(
      enviando: state.enviando,
      porComprobar: state.porComprobar,
    );
  }

  /// Confirma el carrito. [totalMostrado] es el total que la persona vio al
  /// tocar. Devuelve el pedido si existe; `null` si no (el motivo queda en
  /// [EstadoEnvio.aviso]) o si no hizo nada.
  Future<PedidoCreado?> confirmar({required int totalMostrado}) async {
    if (state.enviando || state.porComprobar) return null;
    final membresia = ref.read(membresiaActivaProvider);
    final idMembresia = membresia?.id;
    final distribuidorId = membresia?.distribuidorId;
    final bodega = membresia?.clienteNegocio;
    if (idMembresia == null || distribuidorId == null || bodega == null) {
      return null;
    }
    final generacion = _generacion;
    final espera = ref.read(tiempoEsperaEnvioProvider);
    bool vigente() => _sigueVigente(generacion, idMembresia);

    state = const EstadoEnvio(enviando: true);
    ref.read(carritoBloqueadoProvider.notifier).fijar(true);

    final carrito = ref.read(carritoActualProvider);
    // Con el catálogo que la persona tiene a la vista, igual que el carrito:
    // si ahí un producto ya era solo contado, vio "Contado" y eso se envía.
    final catalogoVisto = ref.read(catalogoProvider).value;
    final opciones = normalizarOpciones(
      ref.read(opcionesPedidoActualesProvider),
      creditoHabilitado: bodega.creditoHabilitado,
      hayProductosSoloContado:
          catalogoVisto != null &&
          resumirCarrito(
            catalogoVisto,
            carrito,
          ).productosSoloContado.isNotEmpty,
    );

    // Con los precios y el stock de ahora, no con los de cuando se abrió el
    // carrito.
    final Catalogo catalogo;
    try {
      catalogo = await ref.refresh(catalogoProvider.future).timeout(espera);
    } catch (_) {
      if (!vigente()) return null;
      return _noEnviado(mensajeSinConexion);
    }
    if (!vigente()) return null;

    final resumen = resumirCarrito(catalogo, carrito);
    if (resumen.tieneProblemas) return _noEnviado(_avisoProductos);

    int? disponible;
    var creditoBloqueado = false;
    if (opciones.condicion == CondicionPago.credito &&
        bodega.creditoHabilitado) {
      try {
        final deuda = await ref.read(
          deudaCreditoProvider(distribuidorId, bodega.id).future,
        );
        disponible = creditoDisponible(bodega: bodega, deudaCentimos: deuda);
      } catch (_) {
        disponible = null;
      }
      if (!vigente()) return null;
      // La deuda vencida bloquea el crédito (como en `crear_pedido`). Si no
      // se puede leer el estado de cuenta, la base decide.
      try {
        final cuenta = await ref.read(estadoCuentaProvider.future);
        creditoBloqueado = cuenta
            .estadoA(ref.read(relojProvider)())
            .creditoBloqueado;
      } catch (_) {
        creditoBloqueado = false;
      }
      if (!vigente()) return null;
    }
    final motivo = motivoBloqueo(
      resumen: resumen,
      opciones: opciones,
      bodega: bodega,
      creditoDisponible: disponible,
      creditoBloqueado: creditoBloqueado,
    );
    if (motivo != null) return _noEnviado(motivo);

    if (resumen.totalCentimos != totalMostrado) {
      return _noEnviado(
        'Los precios cambiaron. El total ahora es '
        '${resumen.totalCentimos.formatoSoles}. Confirma de nuevo.',
      );
    }

    final huella = huellaIntento(carrito, opciones);
    if (_clave == null || _huella != huella) {
      // Otra clave: antes hay que saber que el intento anterior, cuyo
      // resultado no se descartó, no llegó a crearse.
      final pendiente = _clavePendiente;
      if (pendiente != null) {
        final String? existente;
        try {
          existente = await ref
              .read(pedidosRepositorioProvider)
              .idPorClave(
                distribuidorId: distribuidorId,
                clienteId: bodega.id,
                claveIdempotencia: pendiente,
              )
              .timeout(espera);
        } catch (_) {
          if (!vigente()) return null;
          state = const EstadoEnvio(
            porComprobar: true,
            aviso: _avisoSinComprobar,
          );
          return null;
        }
        if (!vigente()) return null;
        if (existente != null) return _exito(existente, eraPendiente: true);
        _clavePendiente = null;
      }
      _clave = nuevaClaveIdempotencia();
      _huella = huella;
    }
    final clave = _clave!;

    final String id;
    try {
      id = await ref
          .read(pedidosRepositorioProvider)
          .crear(
            distribuidorId: distribuidorId,
            items: [
              for (final MapEntry(key: presentacionId, value: cantidad)
                  in carrito.cantidades.entries)
                (presentacionId: presentacionId, cantidad: cantidad),
            ],
            claveIdempotencia: clave,
            despacho: opciones.despacho,
            condicion: opciones.condicion,
            metodo: opciones.metodo,
            nota: opciones.nota.trim().isEmpty ? null : opciones.nota.trim(),
            direccionEntregaId: opciones.direccion?.id,
            comprobanteRuta: comprobanteParaEnviar(
              opciones,
              totalCentimos: resumen.totalCentimos,
            ),
          )
          .timeout(espera);
    } catch (e) {
      if (!vigente()) return null;
      final fallo = clasificarFallo(e);
      if (fallo.tipo == TipoFallo.ambiguo) {
        return _buscarPorClave(
          idMembresia: idMembresia,
          generacion: generacion,
          distribuidorId: distribuidorId,
          clienteId: bodega.id,
          clave: clave,
          tardo: e is TimeoutException,
        );
      }
      // La base respondió: ese pedido no existe.
      if (_clavePendiente == clave) _clavePendiente = null;
      if (fallo.tipo
          case TipoFallo.stock ||
              TipoFallo.noDisponible ||
              TipoFallo.soloContado) {
        ref.invalidate(catalogoProvider);
      }
      // Lo que la base rechazó se quita para que la persona lo vuelva a
      // elegir. Antes de dejar el aviso, y con el carrito ya desbloqueado
      // (bloqueado, las opciones no cambian).
      if (fallo.tipo == TipoFallo.comprobante) {
        _corregirOpciones((o) => o.copyWith(comprobanteRuta: null));
      } else if (fallo.tipo == TipoFallo.direccion) {
        _corregirOpciones((o) => o.copyWith(direccion: null));
        ref.invalidate(direccionesEntregaProvider);
      }
      return _noEnviado(fallo.mensaje);
    }
    if (!vigente()) return null;
    return _exito(id);
  }

  /// Repite solo la búsqueda del pedido por su clave, cuando una anterior no
  /// pudo hacerse. Devuelve el pedido si existía.
  Future<PedidoCreado?> comprobar() async {
    final clave = _clavePendiente;
    if (!state.porComprobar || state.enviando || clave == null) return null;
    final membresia = ref.read(membresiaActivaProvider);
    final idMembresia = membresia?.id;
    final distribuidorId = membresia?.distribuidorId;
    final clienteId = membresia?.clienteNegocioId;
    if (idMembresia == null || distribuidorId == null || clienteId == null) {
      return null;
    }
    state = EstadoEnvio(enviando: true, porComprobar: true, aviso: state.aviso);
    return _buscarPorClave(
      idMembresia: idMembresia,
      generacion: _generacion,
      distribuidorId: distribuidorId,
      clienteId: clienteId,
      clave: clave,
    );
  }

  /// Busca el pedido con [clave]. Con id, es un éxito; si la búsqueda falla,
  /// queda por comprobar. Sin pedido, [clave] queda como pendiente (la
  /// petición pudo seguir en camino) y se desbloquea el carrito, salvo si
  /// [tardo] (la petición de crear no respondió a tiempo): entonces sigue por
  /// comprobar hasta que la persona lo pida otra vez.
  Future<PedidoCreado?> _buscarPorClave({
    required String idMembresia,
    required int generacion,
    required String distribuidorId,
    required String clienteId,
    required String clave,
    bool tardo = false,
  }) async {
    bool vigente() => _sigueVigente(generacion, idMembresia);
    final espera = ref.read(tiempoEsperaEnvioProvider);
    final String? id;
    try {
      id = await ref
          .read(pedidosRepositorioProvider)
          .idPorClave(
            distribuidorId: distribuidorId,
            clienteId: clienteId,
            claveIdempotencia: clave,
          )
          .timeout(espera);
    } catch (_) {
      if (!vigente()) return null;
      _clavePendiente = clave;
      state = const EstadoEnvio(porComprobar: true, aviso: _avisoSinComprobar);
      return null;
    }
    if (!vigente()) return null;
    if (id != null) return _exito(id);
    _clavePendiente = clave;
    if (tardo) {
      state = const EstadoEnvio(porComprobar: true, aviso: _avisoTardo);
      return null;
    }
    return _noEnviado(mensajeSinConexion);
  }

  /// Desbloquea el carrito y cambia las opciones del pedido en curso.
  void _corregirOpciones(OpcionesPedido Function(OpcionesPedido) cambio) {
    ref.read(carritoBloqueadoProvider.notifier).fijar(false);
    ref
        .read(opcionesPedidoActualesProvider.notifier)
        .fijar(cambio(ref.read(opcionesPedidoActualesProvider)));
  }

  /// No se creó nada: deja el [aviso], desbloquea el carrito y conserva la
  /// clave para un reintento.
  PedidoCreado? _noEnviado(String aviso) {
    state = EstadoEnvio(aviso: aviso);
    ref.read(carritoBloqueadoProvider.notifier).fijar(false);
    return null;
  }

  /// El pedido [id] existe: desbloquea primero (un carrito bloqueado ignora
  /// los cambios) y después vacía el carrito y reinicia las opciones.
  PedidoCreado _exito(String id, {bool eraPendiente = false}) {
    _clave = null;
    _huella = null;
    _clavePendiente = null;
    state = const EstadoEnvio();
    ref.read(carritoBloqueadoProvider.notifier).fijar(false);
    ref.read(carritoActualProvider.notifier).vaciar();
    ref
        .read(opcionesPedidoActualesProvider.notifier)
        .fijar(const OpcionesPedido());
    invalidarTrasPedido(ref);
    return (id: id, eraPendiente: eraPendiente);
  }
}
