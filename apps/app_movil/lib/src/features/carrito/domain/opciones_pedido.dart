import 'dart:math' as math;

import 'package:core/core.dart';

import 'lineas_carrito.dart';

/// Largo máximo de la nota para el distribuidor.
const largoMaximoNota = 300;

/// Lo que la bodega elige para su pedido: entrega, pago y nota. Inmutable.
class OpcionesPedido {
  const OpcionesPedido({
    this.despacho = DespachoPedido.reparto,
    this.condicion = CondicionPago.contado,
    this.metodo = MetodoPago.efectivo,
    this.nota = '',
    this.direccion,
    this.comprobanteRuta,
  });

  final DespachoPedido despacho;
  final CondicionPago condicion;
  final MetodoPago metodo;
  final String nota;

  /// Dirección de entrega elegida entre las de la bodega; `null` es la del
  /// negocio.
  final DireccionEntrega? direccion;

  /// Ruta del comprobante de pago ya subido (bucket `comprobantes`); `null`
  /// si no se adjuntó.
  final String? comprobanteRuta;

  /// Copia con cambios. [direccion] y [comprobanteRuta] aceptan `null` para
  /// quitarlos; si no se pasan, se conservan.
  OpcionesPedido copyWith({
    DespachoPedido? despacho,
    CondicionPago? condicion,
    MetodoPago? metodo,
    String? nota,
    Object? direccion = _sinCambio,
    Object? comprobanteRuta = _sinCambio,
  }) => OpcionesPedido(
    despacho: despacho ?? this.despacho,
    condicion: condicion ?? this.condicion,
    metodo: metodo ?? this.metodo,
    nota: nota ?? this.nota,
    direccion: identical(direccion, _sinCambio)
        ? this.direccion
        : direccion as DireccionEntrega?,
    comprobanteRuta: identical(comprobanteRuta, _sinCambio)
        ? this.comprobanteRuta
        : comprobanteRuta as String?,
  );

  @override
  bool operator ==(Object other) =>
      other is OpcionesPedido &&
      other.despacho == despacho &&
      other.condicion == condicion &&
      other.metodo == metodo &&
      other.nota == nota &&
      other.direccion == direccion &&
      other.comprobanteRuta == comprobanteRuta;

  @override
  int get hashCode => Object.hash(
    despacho,
    condicion,
    metodo,
    nota,
    direccion,
    comprobanteRuta,
  );

  @override
  String toString() => 'OpcionesPedido($despacho, $condicion, $metodo)';
}

/// Marca de "este campo no cambia" en [OpcionesPedido.copyWith].
const Object _sinCambio = Object();

/// Si el pedido necesita un comprobante de pago: al contado, con un método
/// que deja constancia (Yape/Plin o transferencia) y con algo que pagar. En
/// efectivo se paga al recibir, y a crédito el pedido se envía directo. Es la
/// misma regla de `crear_pedido` (`docs/contrato.md`, migración 10).
bool exigeComprobante(OpcionesPedido opciones, {required int totalCentimos}) =>
    opciones.condicion == CondicionPago.contado &&
    opciones.metodo != MetodoPago.efectivo &&
    totalCentimos > 0;

/// El comprobante que viaja con el pedido: el adjunto, solo si el pedido lo
/// necesita. Uno adjuntado antes de cambiar a efectivo o a crédito no se
/// envía.
String? comprobanteParaEnviar(
  OpcionesPedido opciones, {
  required int totalCentimos,
}) => exigeComprobante(opciones, totalCentimos: totalCentimos)
    ? opciones.comprobanteRuta
    : null;

/// La dirección a la que va un pedido con reparto: la elegida o, sin elegir,
/// la del negocio. `null` si no hay ninguna.
String? direccionDeEntrega(OpcionesPedido opciones, ClienteNegocio? bodega) {
  final elegida = opciones.direccion?.direccion.trim() ?? '';
  if (elegida.isNotEmpty) return elegida;
  final negocio = bodega?.direccion?.trim() ?? '';
  return negocio.isEmpty ? null : negocio;
}

/// Crédito que le queda a [bodega]: su límite menos [deudaCentimos], sin
/// bajar de 0. `null` si no tiene crédito habilitado o no tiene límite.
int? creditoDisponible({
  required ClienteNegocio? bodega,
  required int deudaCentimos,
}) {
  if (bodega == null || !bodega.creditoHabilitado) return null;
  final limite = bodega.limiteCreditoCentimos;
  if (limite == null) return null;
  return math.max(0, limite - deudaCentimos);
}

/// Por qué todavía no se puede confirmar el pedido; `null` si se puede.
/// [creditoDisponible] es `null` si no se pudo calcular. Con
/// [creditoBloqueado] (deuda vencida) no se puede pedir a crédito, sin
/// importar el disponible.
String? motivoBloqueo({
  required ResumenCarrito resumen,
  required OpcionesPedido opciones,
  required ClienteNegocio? bodega,
  required int? creditoDisponible,
  required bool creditoBloqueado,
}) {
  if (resumen.vacio) return 'Tu carrito está vacío.';
  if (resumen.tieneProblemas) {
    return 'Corrige los productos marcados para continuar.';
  }
  if (opciones.despacho == DespachoPedido.reparto &&
      direccionDeEntrega(opciones, bodega) == null) {
    return 'Agrega la dirección de tu negocio para pedir con reparto.';
  }
  if (opciones.condicion == CondicionPago.credito) {
    if (creditoBloqueado) {
      return 'Tienes deuda vencida. Paga para volver a comprar a crédito.';
    }
    final soloContado = resumen.productosSoloContado;
    if (soloContado.isNotEmpty) {
      return '${avisoSoloContado(soloContado)} Elige Contado o '
          '${soloContado.length == 1 ? 'quítalo' : 'quítalos'} del carrito.';
    }
    if (creditoDisponible == null) {
      return 'No pudimos consultar tu crédito. Inténtalo de nuevo.';
    }
    if (resumen.totalCentimos > creditoDisponible) {
      return 'El total supera tu crédito disponible.';
    }
  }
  if (exigeComprobante(opciones, totalCentimos: resumen.totalCentimos) &&
      opciones.comprobanteRuta == null) {
    return 'Adjunta el comprobante de tu pago para enviar el pedido.';
  }
  return null;
}

/// Por qué un carrito con [nombres] (ver
/// [ResumenCarrito.productosSoloContado]) no se puede pagar a crédito.
String avisoSoloContado(List<String> nombres) => nombres.length == 1
    ? '${nombres.single} solo se vende al contado.'
    : '${nombres.length} productos de tu carrito solo se venden al contado.';

/// Las [opciones] tal como se envían y se muestran: si la bodega ya no tiene
/// crédito habilitado, o el carrito que la persona ve tiene un producto que
/// solo se vende al contado ([hayProductosSoloContado]), se pide al contado.
/// La vista y el envío usan esta misma función para no discrepar.
OpcionesPedido normalizarOpciones(
  OpcionesPedido opciones, {
  required bool creditoHabilitado,
  bool hayProductosSoloContado = false,
}) {
  if ((!creditoHabilitado || hayProductosSoloContado) &&
      opciones.condicion == CondicionPago.credito) {
    return opciones.copyWith(condicion: CondicionPago.contado);
  }
  return opciones;
}
