import 'dart:convert';
import 'dart:math';

import '../../carrito/domain/carrito.dart';
import '../../carrito/domain/opciones_pedido.dart';

/// UUID v4 en minúsculas, para `p_clave_idempotencia`. Sin [azar] usa
/// `Random.secure`.
String nuevaClaveIdempotencia([Random? azar]) {
  final random = azar ?? Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40; // versión 4
  bytes[8] = (bytes[8] & 0x3f) | 0x80; // variante RFC 4122
  final hex = [for (final b in bytes) b.toRadixString(16).padLeft(2, '0')];
  return '${hex.sublist(0, 4).join()}-${hex.sublist(4, 6).join()}-'
      '${hex.sublist(6, 8).join()}-${hex.sublist(8, 10).join()}-'
      '${hex.sublist(10).join()}';
}

/// Resume el contenido del intento de compra: igual si y solo si el
/// [carrito] tiene las mismas líneas (en cualquier orden) y las [opciones]
/// son las mismas. La clave de idempotencia se renueva cuando cambia.
String huellaIntento(Carrito carrito, OpcionesPedido opciones) {
  final lineas = carrito.cantidades.entries.toList()
    ..sort((a, b) => a.key.compareTo(b.key));
  return jsonEncode([
    [
      for (final linea in lineas) [linea.key, linea.value],
    ],
    opciones.despacho.name,
    opciones.condicion.name,
    opciones.metodo.name,
    opciones.nota,
    opciones.direccion?.id,
    opciones.comprobanteRuta,
  ]);
}
