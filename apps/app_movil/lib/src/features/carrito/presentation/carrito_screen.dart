import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/rutas.dart';
import '../../../shared/lectura_vigente.dart';
import '../../../shared/tema_app.dart';
import '../../../shared/widgets/hoja_origen_imagen.dart';
import '../../catalogo/presentation/catalogo_providers.dart';
import '../../catalogo/presentation/widgets/mensaje_estado.dart';
import '../../direcciones/presentation/hoja_elegir_direccion.dart';
import '../../inicio/presentation/inicio_providers.dart';
import '../../pagos/presentation/cuenta_providers.dart';
import '../../pedidos/presentation/envio_pedido.dart';
import '../../sesion/presentation/sesion_activa.dart';
import '../domain/lineas_carrito.dart';
import '../domain/opciones_pedido.dart';
import 'carrito_providers.dart';
import 'widgets/linea_carrito_tile.dart';
import 'widgets/tarjeta_entrega_pago.dart';

/// El carrito: líneas, entrega y pago, total y "Confirmar pedido". Se usa
/// como pestaña (`/carrito`) y encima del detalle de un producto.
class CarritoScreen extends ConsumerWidget {
  const CarritoScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final carrito = ref.watch(carritoActualProvider);
    final bloqueado = ref.watch(carritoBloqueadoProvider);
    final vacio = carrito.lineas == 0;

    return Scaffold(
      backgroundColor: ColoresApp.fondoPantalla,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Encabezado(
              alVaciar: vacio || bloqueado ? null : () => _vaciar(context, ref),
            ),
            Expanded(child: vacio ? const _CarritoVacio() : const _Detalle()),
          ],
        ),
      ),
      bottomNavigationBar: vacio ? null : const _BarraConfirmar(),
    );
  }

  Future<void> _vaciar(BuildContext context, WidgetRef ref) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: const Text('¿Vaciar el carrito?'),
        content: const Text('Se quitarán todos los productos.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contexto).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(contexto).pop(true),
            child: const Text('Vaciar carrito'),
          ),
        ],
      ),
    );
    if (confirmado == true && context.mounted) {
      ref.read(carritoActualProvider.notifier).vaciar();
    }
  }
}

class _Encabezado extends StatelessWidget {
  const _Encabezado({required this.alVaciar});

  final VoidCallback? alVaciar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
      child: Row(
        children: [
          // Encima del detalle hay a dónde volver; como pestaña, no.
          if (context.canPop()) const BackButton(),
          Expanded(
            child: Text(
              'Mi carrito',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ),
          TextButton(onPressed: alVaciar, child: const Text('Vaciar')),
        ],
      ),
    );
  }
}

class _CarritoVacio extends StatelessWidget {
  const _CarritoVacio();

  @override
  Widget build(BuildContext context) {
    return MensajeEstado(
      icono: Icons.shopping_cart_outlined,
      mensaje: 'Tu carrito está vacío',
      accion: 'Ir al catálogo',
      alAccion: () => context.go(AppRutas.catalogo),
    );
  }
}

/// Todo lo que el carrito con líneas necesita para pintarse y decidir si se
/// puede confirmar. Lo calculan [_Detalle] y [_BarraConfirmar] con el mismo
/// código para que nunca discrepen.
class _Vista {
  const _Vista({
    required this.resumen,
    required this.opciones,
    required this.bodega,
    required this.distribuidorId,
    required this.creditoDisponible,
    required this.consultandoCredito,
    required this.falloCredito,
    required this.creditoBloqueado,
  });

  /// El carrito cruzado con el catálogo vigente.
  final ResumenCarrito resumen;

  /// Las opciones tal como se envían (ver [normalizarOpciones]).
  final OpcionesPedido opciones;
  final ClienteNegocio? bodega;
  final String? distribuidorId;
  final int? creditoDisponible;
  final bool consultandoCredito;
  final bool falloCredito;

  /// La bodega tiene deuda vencida: la base rechaza pedidos a crédito.
  final bool creditoBloqueado;

  bool get creditoInsuficiente =>
      creditoDisponible != null && resumen.totalCentimos > creditoDisponible!;

  String? get motivo => motivoBloqueo(
    resumen: resumen,
    opciones: opciones,
    bodega: bodega,
    creditoDisponible: creditoDisponible,
    creditoBloqueado: creditoBloqueado,
  );
}

/// La [_Vista] del carrito, o `null` si el catálogo vigente aún no llegó.
_Vista? _armarVista(WidgetRef ref) {
  final (:lectura, :catalogo) = observarCatalogo(ref);
  if (catalogo == null) return null;
  final carrito = ref.watch(carritoActualProvider);
  final membresia = ref.watch(membresiaActivaProvider);
  final bodega = membresia?.clienteNegocio;
  final creditoHabilitado = bodega?.creditoHabilitado ?? false;
  final resumen = resumirCarrito(catalogo, carrito);
  // Las mismas opciones que usa el envío: sin crédito, o con un producto que
  // solo se vende al contado, se pide al contado.
  final opciones = normalizarOpciones(
    ref.watch(opcionesPedidoActualesProvider),
    creditoHabilitado: creditoHabilitado,
    hayProductosSoloContado: resumen.productosSoloContado.isNotEmpty,
  );

  final distribuidorId = membresia?.distribuidorId;
  final clienteId = membresia?.clienteNegocioId;
  AsyncValue<int>? deuda;
  if (creditoHabilitado && distribuidorId != null && clienteId != null) {
    deuda = ref.watch(deudaCreditoProvider(distribuidorId, clienteId));
  }
  final valorDeuda = deuda?.value;
  // Con deuda vencida la base rechaza todo pedido a crédito. Mientras el
  // estado de cuenta no llega (o falla) no se bloquea: la base decide.
  final creditoBloqueado =
      creditoHabilitado &&
      (observarEstadoCuenta(ref).cuenta
              ?.estadoA(ref.watch(relojProvider)())
              .creditoBloqueado ??
          false);
  return _Vista(
    resumen: resumen,
    opciones: opciones,
    bodega: bodega,
    distribuidorId: distribuidorId,
    creditoDisponible: valorDeuda == null
        ? null
        : creditoDisponible(bodega: bodega, deudaCentimos: valorDeuda),
    consultandoCredito: deuda != null && deuda.isLoading,
    falloCredito: deuda != null && valorDeuda == null && deuda.hasError,
    creditoBloqueado: creditoBloqueado,
  );
}

class _Detalle extends ConsumerWidget {
  const _Detalle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vista = _armarVista(ref);
    if (vista == null) {
      final (:lectura, catalogo: _) = observarCatalogo(ref);
      return !lectura.mostrarError
          ? const Center(child: CircularProgressIndicator())
          : MensajeEstado(
              icono: Icons.cloud_off_outlined,
              mensaje: 'No pudimos cargar tu carrito.',
              accion: 'Reintentar',
              alAccion: () => ref.invalidate(catalogoProvider),
            );
    }

    final bloqueado = ref.watch(carritoBloqueadoProvider);
    final carrito = ref.read(carritoActualProvider.notifier);
    final bodega = vista.bodega;
    final clienteId = bodega?.id;
    final distribuidorId = vista.distribuidorId;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      children: [
        for (final linea in vista.resumen.lineas) ...[
          LineaCarritoTile(
            key: ValueKey('linea-${linea.presentacionId}'),
            linea: linea,
            alSumar: bloqueado || linea.cantidad >= linea.disponible
                ? null
                : () => carrito.fijar(
                    linea.presentacionId,
                    linea.cantidad + 1,
                    disponible: linea.disponible,
                  ),
            alRestar: bloqueado
                ? null
                : () => linea.cantidad <= 1
                      ? carrito.quitar(linea.presentacionId)
                      : carrito.fijar(
                          linea.presentacionId,
                          linea.cantidad - 1,
                          disponible: linea.disponible,
                        ),
            alQuitar: bloqueado
                ? null
                : () => carrito.quitar(linea.presentacionId),
            alAjustar: bloqueado
                ? null
                : () => carrito.fijar(
                    linea.presentacionId,
                    linea.disponible,
                    disponible: linea.disponible,
                  ),
          ),
          const SizedBox(height: 12),
        ],
        TarjetaEntregaPago(
          opciones: vista.opciones,
          alCambiar: ref.read(opcionesPedidoActualesProvider.notifier).fijar,
          habilitado: !bloqueado,
          direccion: direccionDeEntrega(vista.opciones, bodega),
          etiquetaDireccion: vista.opciones.direccion?.etiqueta,
          alCambiarDireccion: () => _cambiarDireccion(
            context,
            ref,
            direccionNegocio: bodega?.direccion,
          ),
          pideComprobante: exigeComprobante(
            vista.opciones,
            totalCentimos: vista.resumen.totalCentimos,
          ),
          subiendoComprobante: ref.watch(subidaComprobanteProvider),
          alAdjuntarComprobante: () => _adjuntarComprobante(context, ref),
          creditoHabilitado: bodega?.creditoHabilitado ?? false,
          productosSoloContado: vista.resumen.productosSoloContado,
          creditoDisponible: vista.creditoDisponible,
          consultandoCredito: vista.consultandoCredito,
          falloCredito: vista.falloCredito,
          creditoInsuficiente: vista.creditoInsuficiente,
          creditoBloqueado: vista.creditoBloqueado,
          alReintentarCredito: () {
            if (distribuidorId != null && clienteId != null) {
              ref.invalidate(deudaCreditoProvider(distribuidorId, clienteId));
            }
          },
        ),
      ],
    );
  }
}

/// Abre la hoja para elegir a dónde va el pedido y aplica lo elegido: la
/// dirección queda en las opciones, o se va a la pantalla que la persona
/// pidió.
Future<void> _cambiarDireccion(
  BuildContext context,
  WidgetRef ref, {
  required String? direccionNegocio,
}) async {
  final router = GoRouter.of(context);
  final eleccion = await mostrarHojaElegirDireccion(
    context,
    direccionNegocio: direccionNegocio,
    elegidaId: ref.read(opcionesPedidoActualesProvider).direccion?.id,
  );
  switch (eleccion) {
    case null:
      return;
    case EntregarEn(:final direccion):
      ref
          .read(opcionesPedidoActualesProvider.notifier)
          .fijar(
            ref
                .read(opcionesPedidoActualesProvider)
                .copyWith(direccion: direccion),
          );
    case EditarDireccionNegocio():
      router.go(AppRutas.datosNegocioDesdeCarrito);
    case AdministrarDirecciones():
      router.go(AppRutas.direcciones);
  }
}

/// Pregunta de dónde sale el comprobante (cámara o galería), lo sube y lo
/// deja adjunto al pedido; si falla, avisa.
Future<void> _adjuntarComprobante(BuildContext context, WidgetRef ref) async {
  final avisos = ScaffoldMessenger.of(context);
  final subida = ref.read(subidaComprobanteProvider.notifier);
  final eleccion = await mostrarHojaOrigenImagen(context);
  if (eleccion is! ElegirDesde) return;
  final aviso = await subida.adjuntar(eleccion.origen);
  if (aviso == null) return;
  avisos
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(aviso)));
}

/// Subtotal, total, el motivo por el que no se puede confirmar y el botón.
class _BarraConfirmar extends ConsumerWidget {
  const _BarraConfirmar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vista = _armarVista(ref);
    final textos = Theme.of(context).textTheme;
    final unidades = vista?.resumen.unidades ?? 0;
    final total = vista?.resumen.totalCentimos ?? 0;
    final estilo = textos.bodyLarge;

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: ColoresApp.borde)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (vista != null) ...[
                _FilaMonto(
                  etiqueta:
                      'Subtotal ($unidades ${unidades == 1 ? 'producto' : 'productos'})',
                  monto: total.formatoSoles,
                  estilo: estilo?.copyWith(color: ColoresApp.textoSuave),
                ),
                const SizedBox(height: 4),
                _FilaMonto(
                  etiqueta: 'Total',
                  monto: total.formatoSoles,
                  estilo: textos.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
              ],
              BotonConfirmarPedido(
                motivoBloqueo: vista?.motivo,
                cargando: vista == null,
                totalCentimos: total,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilaMonto extends StatelessWidget {
  const _FilaMonto({
    required this.etiqueta,
    required this.monto,
    required this.estilo,
  });

  final String etiqueta;
  final String monto;
  final TextStyle? estilo;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(etiqueta, style: estilo)),
        Text(monto, style: estilo),
      ],
    );
  }
}

/// "Confirmar pedido": habilitado solo sin [motivoBloqueo], sin un envío en
/// curso y con el carrito sin bloquear. Si hay motivo, se muestra encima del
/// botón; también el aviso del último intento y, si no se pudo saber si el
/// pedido se creó, "Comprobar de nuevo" en lugar de confirmar.
///
/// Al crearse el pedido navega a "Pedido enviado" (con `go`, para que atrás
/// no vuelva al carrito).
class BotonConfirmarPedido extends ConsumerWidget {
  const BotonConfirmarPedido({
    required this.motivoBloqueo,
    required this.cargando,
    required this.totalCentimos,
    super.key,
  });

  /// Por qué no se puede confirmar; `null` si se puede.
  final String? motivoBloqueo;

  /// Todavía no hay un catálogo vigente: no hay nada que confirmar.
  final bool cargando;

  /// El total que la persona está viendo; el envío lo compara con el que
  /// resulta de releer el catálogo.
  final int totalCentimos;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final envio = ref.watch(envioPedidoProvider);
    final bloqueado = ref.watch(carritoBloqueadoProvider);
    final notifier = ref.read(envioPedidoProvider.notifier);
    // Un aviso viejo no vale para un carrito distinto.
    ref
      ..listen(carritoActualProvider, (_, _) => notifier.descartarAviso())
      ..listen(
        opcionesPedidoActualesProvider,
        (_, _) => notifier.descartarAviso(),
      );

    final textos = Theme.of(context).textTheme;
    final aviso = envio.aviso;
    final motivo = motivoBloqueo;

    Future<void> ir(Future<PedidoCreado?> Function() accion) async {
      // Antes del `await`: aunque la pantalla ya no esté, el pedido existe y
      // hay que llevar a su confirmación.
      final router = GoRouter.of(context);
      final pedido = await accion();
      if (pedido != null) {
        router.go(
          AppRutas.pedidoEnviado(pedido.id, anterior: pedido.eraPendiente),
        );
      }
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (aviso != null) ...[
          _Aviso(
            texto: aviso,
            alCerrar: envio.porComprobar ? null : notifier.descartarAviso,
          ),
          const SizedBox(height: 8),
        ],
        if (cargando)
          Text(
            'Cargando…',
            textAlign: TextAlign.center,
            style: textos.bodyMedium?.copyWith(color: ColoresApp.textoSuave),
          )
        else if (motivo != null) ...[
          Text(
            motivo,
            textAlign: TextAlign.center,
            style: textos.bodyMedium?.copyWith(color: ColoresApp.error),
          ),
        ],
        const SizedBox(height: 8),
        if (envio.porComprobar)
          FilledButton(
            onPressed: envio.enviando ? null : () => ir(notifier.comprobar),
            child: Text(envio.enviando ? 'Comprobando…' : 'Comprobar de nuevo'),
          )
        else
          FilledButton(
            onPressed: cargando || motivo != null || envio.enviando || bloqueado
                ? null
                : () => ir(
                    () => notifier.confirmar(totalMostrado: totalCentimos),
                  ),
            child: Text(envio.enviando ? 'Enviando…' : 'Confirmar pedido'),
          ),
      ],
    );
  }
}

/// El resultado del último intento de envío, con "cerrar" si se puede.
class _Aviso extends StatelessWidget {
  const _Aviso({required this.texto, required this.alCerrar});

  final String texto;
  final VoidCallback? alCerrar;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
      decoration: BoxDecoration(
        color: ColoresApp.fondoError,
        borderRadius: BorderRadius.circular(radioApp),
      ),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                texto,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: ColoresApp.error),
              ),
            ),
          ),
          if (alCerrar != null)
            IconButton(
              tooltip: 'Cerrar aviso',
              onPressed: alCerrar,
              icon: const Icon(Icons.close, size: 20),
              color: ColoresApp.error,
            ),
        ],
      ),
    );
  }
}
