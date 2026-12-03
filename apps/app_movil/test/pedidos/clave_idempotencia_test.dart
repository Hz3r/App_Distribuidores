import 'dart:math';

import 'package:app_movil/src/features/carrito/domain/carrito.dart';
import 'package:app_movil/src/features/carrito/domain/opciones_pedido.dart';
import 'package:app_movil/src/features/pedidos/domain/clave_idempotencia.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

import '../soporte/fabricas_cliente.dart';

final _uuidV4 = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);

Carrito carritoDe(Map<String, int> lineas) {
  var carrito = const Carrito.vacio();
  lineas.forEach((id, n) {
    carrito = carrito.agregar(id, n, disponible: 1000);
  });
  return carrito;
}

void main() {
  group('nuevaClaveIdempotencia', () {
    test('es un UUID v4 en minúsculas', () {
      for (var i = 0; i < 50; i++) {
        expect(nuevaClaveIdempotencia(), matches(_uuidV4));
      }
    });

    test('dos llamadas difieren', () {
      expect(nuevaClaveIdempotencia(), isNot(nuevaClaveIdempotencia()));
    });

    test('con el mismo azar da la misma clave (determinista para probar)', () {
      expect(
        nuevaClaveIdempotencia(Random(7)),
        nuevaClaveIdempotencia(Random(7)),
      );
      expect(nuevaClaveIdempotencia(Random(7)), matches(_uuidV4));
    });
  });

  group('huellaIntento', () {
    const opciones = OpcionesPedido();
    final base = carritoDe({'a': 2, 'b': 1});

    test('igual para el mismo contenido armado en distinto orden', () {
      expect(
        huellaIntento(carritoDe({'b': 1, 'a': 2}), opciones),
        huellaIntento(base, opciones),
      );
      expect(
        huellaIntento(
          carritoDe({'a': 1, 'b': 1}).agregar('a', 1, disponible: 9),
          opciones,
        ),
        huellaIntento(base, opciones),
      );
    });

    test('cambia con la cantidad de una línea', () {
      expect(
        huellaIntento(carritoDe({'a': 3, 'b': 1}), opciones),
        isNot(huellaIntento(base, opciones)),
      );
    });

    test('cambia al agregar o quitar una línea', () {
      expect(
        huellaIntento(base.quitar('b'), opciones),
        isNot(huellaIntento(base, opciones)),
      );
      expect(
        huellaIntento(base.agregar('c', 1, disponible: 9), opciones),
        isNot(huellaIntento(base, opciones)),
      );
    });

    test('cambia con la dirección elegida y con el comprobante', () {
      final huella = huellaIntento(base, opciones);
      expect(
        huellaIntento(
          base,
          opciones.copyWith(direccion: direccionDePrueba('dir-1')),
        ),
        isNot(huella),
      );
      expect(
        huellaIntento(base, opciones.copyWith(comprobanteRuta: 'ruta')),
        isNot(huella),
      );
    });

    test('cambia con el despacho, la condición, el método y la nota', () {
      final huella = huellaIntento(base, opciones);
      expect(
        huellaIntento(base, opciones.copyWith(despacho: DespachoPedido.recojo)),
        isNot(huella),
      );
      expect(
        huellaIntento(
          base,
          opciones.copyWith(condicion: CondicionPago.credito),
        ),
        isNot(huella),
      );
      expect(
        huellaIntento(
          base,
          opciones.copyWith(metodo: MetodoPago.transferencia),
        ),
        isNot(huella),
      );
      expect(
        huellaIntento(base, opciones.copyWith(nota: 'hola')),
        isNot(huella),
      );
    });

    test('opciones iguales dan la misma huella', () {
      expect(
        huellaIntento(base, const OpcionesPedido(nota: 'x')),
        huellaIntento(base, const OpcionesPedido(nota: 'x')),
      );
    });

    test('ids y notas que se parecen al separador no chocan', () {
      expect(
        huellaIntento(carritoDe({'a:1': 1}), opciones),
        isNot(
          huellaIntento(carritoDe({'a': 1}), opciones.copyWith(nota: ':1')),
        ),
      );
    });
  });
}
