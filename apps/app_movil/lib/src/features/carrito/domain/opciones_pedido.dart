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
  });

  final DespachoPedido despacho;
  final CondicionPago condicion;
  final MetodoPago metodo;
  final String nota;

  OpcionesPedido copyWith({
    DespachoPedido? despacho,
    CondicionPago? condicion,
    MetodoPago? metodo,
    String? nota,
  }) => OpcionesPedido(
    despacho: despacho ?? this.despacho,
    condicion: condicion ?? this.condicion,
    metodo: metodo ?? this.metodo,
    nota: nota ?? this.nota,
  );

  @override
  bool operator ==(Object other) =>
      other is OpcionesPedido &&
      other.despacho == despacho &&
      other.condicion == condicion &&
      other.metodo == metodo &&
      other.nota == nota;

  @override
  int get hashCode => Object.hash(despacho, condicion, metodo, nota);

  @override
  String toString() => 'OpcionesPedido($despacho, $condicion, $metodo)';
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
/// [creditoDisponible] es `null` si no se pudo calcular.
String? motivoBloqueo({
  required ResumenCarrito resumen,
  required OpcionesPedido opciones,
  required ClienteNegocio? bodega,
  required int? creditoDisponible,
}) {
  if (resumen.vacio) return 'Tu carrito está vacío.';
  if (resumen.tieneProblemas) {
    return 'Corrige los productos marcados para continuar.';
  }
  if (opciones.despacho == DespachoPedido.reparto &&
      (bodega?.direccion?.trim().isEmpty ?? true)) {
    return 'Agrega la dirección de tu negocio para pedir con reparto.';
  }
  if (opciones.condicion == CondicionPago.credito) {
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
