import 'package:core/core.dart';

import '../../carrito/domain/carrito.dart';
import '../../carrito/domain/lineas_carrito.dart';
import '../../catalogo/domain/catalogo.dart';
import '../../catalogo/domain/disponibilidad.dart';

/// Qué pasó al repetir un pedido: el [carrito] resultante y cuántas líneas
/// entraron completas ([agregados]), entraron con menos unidades por el stock
/// ([ajustados]) o no entraron ([noDisponibles]).
typedef ResultadoRepetir = ({
  Carrito carrito,
  int agregados,
  int ajustados,
  int noDisponibles,
});

/// Suma al [carrito] cada línea de [pedido] que siga en [catalogo], acotada
/// por lo disponible (descontando lo que el carrito ya reserva del mismo
/// producto) y a los precios actuales. No quita lo que ya había. Lógica pura.
ResultadoRepetir repetirPedido({
  required Pedido pedido,
  required Catalogo catalogo,
  required Carrito carrito,
}) {
  final enCatalogo = presentacionesEnCatalogo(catalogo);
  var actual = carrito;
  var agregados = 0;
  var ajustados = 0;
  var noDisponibles = 0;
  for (final item in pedido.items) {
    final hallada = enCatalogo[item.presentacionId];
    if (hallada == null) {
      noDisponibles++;
      continue;
    }
    final (producto, presentacion) = hallada;
    final antes = actual.cantidadDe(item.presentacionId);
    actual = actual.agregar(
      item.presentacionId,
      item.cantidad,
      disponible: disponibleEnCarrito(
        producto: producto,
        presentacion: presentacion,
        carrito: actual,
      ),
    );
    final entraron = actual.cantidadDe(item.presentacionId) - antes;
    if (entraron >= item.cantidad) {
      agregados++;
    } else if (entraron > 0) {
      ajustados++;
    } else {
      noDisponibles++;
    }
  }
  return (
    carrito: actual,
    agregados: agregados,
    ajustados: ajustados,
    noDisponibles: noDisponibles,
  );
}

/// El aviso del resultado de repetir. Los ajustados también entraron, así que
/// cuentan entre los agregados.
String mensajeRepetir(ResultadoRepetir r) {
  final entraron = r.agregados + r.ajustados;
  if (entraron == 0) {
    return 'Ningún producto de este pedido está disponible ahora.';
  }
  return [
    entraron == 1
        ? 'Se agregó 1 producto.'
        : 'Se agregaron $entraron productos.',
    if (r.ajustados == 1)
      '1 se ajustó por stock.'
    else if (r.ajustados > 1)
      '${r.ajustados} se ajustaron por stock.',
    if (r.noDisponibles == 1)
      '1 ya no está disponible.'
    else if (r.noDisponibles > 1)
      '${r.noDisponibles} ya no están disponibles.',
  ].join(' ');
}
