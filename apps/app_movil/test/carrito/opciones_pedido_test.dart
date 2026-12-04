import 'package:app_movil/src/features/carrito/domain/carrito.dart';
import 'package:app_movil/src/features/carrito/domain/lineas_carrito.dart';
import 'package:app_movil/src/features/carrito/domain/opciones_pedido.dart';
import 'package:app_movil/src/features/catalogo/domain/catalogo.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

import '../catalogo/fabricas.dart';
import '../soporte/fabricas_cliente.dart';

ClienteNegocio bodega({
  String? direccion = 'Av. Los Olivos 123',
  bool credito = false,
  int? limite,
}) => ClienteNegocio(
  id: 'cn-d1',
  distribuidorId: 'd1',
  nombreNegocio: 'Bodega',
  direccion: direccion,
  activo: true,
  creadoEn: DateTime.utc(2026),
  creditoHabilitado: credito,
  limiteCreditoCentimos: limite,
);

/// Un carrito de [cantidad] unidades de un producto de S/ 10 con stock. Con
/// [soloContado], lleva además una unidad de cada producto con ese nombre,
/// que solo se venden al contado.
ResumenCarrito resumenDe({
  int cantidad = 1,
  bool conProblema = false,
  List<String> soloContado = const [],
}) {
  final catalogo = Catalogo(
    distribuidorId: 'd1',
    clienteNegocioId: 'cn-d1',
    categorias: [categoria('c1')],
    productos: [
      producto(
        'p1',
        stockFisico: 100,
        presentaciones: [
          presentacion('p1-u', productoId: 'p1', precioBase: 1000),
        ],
      ),
      for (final nombre in soloContado)
        producto('sc-$nombre', nombre: nombre, aceptaCredito: false),
    ],
    preciosLista: const {},
  );
  var carrito = const Carrito.vacio();
  if (cantidad > 0) {
    carrito = carrito.agregar('p1-u', cantidad, disponible: 100);
  }
  for (final nombre in soloContado) {
    carrito = carrito.agregar('sc-$nombre-u', 1, disponible: 100);
  }
  if (conProblema) carrito = carrito.agregar('fantasma', 1, disponible: 10);
  return resumirCarrito(catalogo, carrito);
}

void main() {
  group('OpcionesPedido', () {
    test('valores por defecto', () {
      const o = OpcionesPedido();
      expect(o.despacho, DespachoPedido.reparto);
      expect(o.condicion, CondicionPago.contado);
      expect(o.metodo, MetodoPago.efectivo);
      expect(o.nota, '');
    });

    test('copyWith cambia solo lo pedido; == y hashCode por valor', () {
      const base = OpcionesPedido();
      final otra = base.copyWith(despacho: DespachoPedido.recojo);
      expect(otra.despacho, DespachoPedido.recojo);
      expect(otra.condicion, base.condicion);
      expect(otra, isNot(base));
      expect(otra.copyWith(despacho: DespachoPedido.reparto), base);
      expect(
        const OpcionesPedido(nota: 'x').hashCode,
        const OpcionesPedido(nota: 'x').hashCode,
      );
    });

    test('la nota admite hasta 300 caracteres', () {
      expect(largoMaximoNota, 300);
    });
  });

  group('creditoDisponible', () {
    test('null sin bodega', () {
      expect(creditoDisponible(bodega: null, deudaCentimos: 0), isNull);
    });

    test('null si no tiene crédito habilitado', () {
      expect(
        creditoDisponible(
          bodega: bodega(credito: false, limite: 50000),
          deudaCentimos: 0,
        ),
        isNull,
      );
    });

    test('null si no tiene límite', () {
      expect(
        creditoDisponible(bodega: bodega(credito: true), deudaCentimos: 0),
        isNull,
      );
    });

    test('límite menos deuda', () {
      expect(
        creditoDisponible(
          bodega: bodega(credito: true, limite: 50000),
          deudaCentimos: 18000,
        ),
        32000,
      );
    });

    test('nunca baja de 0', () {
      expect(
        creditoDisponible(
          bodega: bodega(credito: true, limite: 50000),
          deudaCentimos: 70000,
        ),
        0,
      );
    });
  });

  group('motivoBloqueo', () {
    String? motivo({
      ResumenCarrito? resumen,
      OpcionesPedido opciones = const OpcionesPedido(),
      ClienteNegocio? bodegaDada,
      int? credito,
      bool bloqueado = false,
      bool sinBodega = false,
    }) => motivoBloqueo(
      resumen: resumen ?? resumenDe(),
      opciones: opciones,
      bodega: sinBodega ? null : (bodegaDada ?? bodega()),
      creditoDisponible: credito,
      creditoBloqueado: bloqueado,
    );

    test('carrito vacío', () {
      expect(motivo(resumen: resumenDe(cantidad: 0)), 'Tu carrito está vacío.');
    });

    test('con problemas', () {
      expect(
        motivo(resumen: resumenDe(conProblema: true)),
        'Corrige los productos marcados para continuar.',
      );
    });

    test('vacío gana a problemas', () {
      // Sin líneas no puede haber problemas; el vacío va primero igual.
      expect(
        motivo(
          resumen: resumenDe(cantidad: 0),
          opciones: const OpcionesPedido(condicion: CondicionPago.credito),
        ),
        'Tu carrito está vacío.',
      );
    });

    test('problemas ganan a la dirección y al crédito', () {
      expect(
        motivo(
          resumen: resumenDe(conProblema: true),
          bodegaDada: bodega(direccion: null),
          opciones: const OpcionesPedido(condicion: CondicionPago.credito),
        ),
        'Corrige los productos marcados para continuar.',
      );
    });

    test('a crédito con un producto solo contado: lo nombra', () {
      const credito = OpcionesPedido(condicion: CondicionPago.credito);
      expect(
        motivo(
          resumen: resumenDe(soloContado: ['Cigarros']),
          opciones: credito,
          bodegaDada: bodega(credito: true, limite: 100000),
          credito: 100000,
        ),
        'Cigarros solo se vende al contado. Elige Contado o quítalo del '
        'carrito.',
      );
      expect(
        motivo(
          resumen: resumenDe(soloContado: ['Cigarros', 'Hielo']),
          opciones: credito,
          bodegaDada: bodega(credito: true, limite: 100000),
          credito: 100000,
        ),
        '2 productos de tu carrito solo se venden al contado. Elige Contado '
        'o quítalos del carrito.',
      );
    });

    test('al contado, un producto solo contado no bloquea', () {
      expect(motivo(resumen: resumenDe(soloContado: ['Cigarros'])), isNull);
    });

    test('reparto sin dirección', () {
      const texto = 'Agrega la dirección de tu negocio para pedir con reparto.';
      expect(motivo(bodegaDada: bodega(direccion: null)), texto);
      expect(motivo(bodegaDada: bodega(direccion: '   ')), texto);
      expect(motivo(sinBodega: true), texto);
    });

    test('recojo no pide dirección', () {
      expect(
        motivo(
          bodegaDada: bodega(direccion: null),
          opciones: const OpcionesPedido(despacho: DespachoPedido.recojo),
        ),
        isNull,
      );
    });

    test('la dirección gana al crédito', () {
      expect(
        motivo(
          bodegaDada: bodega(direccion: null),
          opciones: const OpcionesPedido(condicion: CondicionPago.credito),
          credito: null,
        ),
        'Agrega la dirección de tu negocio para pedir con reparto.',
      );
    });

    test('crédito sin disponible conocido', () {
      expect(
        motivo(
          opciones: const OpcionesPedido(condicion: CondicionPago.credito),
          credito: null,
        ),
        'No pudimos consultar tu crédito. Inténtalo de nuevo.',
      );
    });

    test('crédito con total mayor al disponible', () {
      // 2 × S/ 10 = 2000.
      expect(
        motivo(
          resumen: resumenDe(cantidad: 2),
          opciones: const OpcionesPedido(condicion: CondicionPago.credito),
          credito: 1999,
        ),
        'El total supera tu crédito disponible.',
      );
    });

    test('crédito con total igual al disponible: sin bloqueo', () {
      expect(
        motivo(
          resumen: resumenDe(cantidad: 2),
          opciones: const OpcionesPedido(condicion: CondicionPago.credito),
          credito: 2000,
        ),
        isNull,
      );
    });

    test('crédito bloqueado por deuda vencida', () {
      const texto =
          'Tienes deuda vencida. Paga para volver a comprar a '
          'crédito.';
      const aCredito = OpcionesPedido(condicion: CondicionPago.credito);
      expect(motivo(opciones: aCredito, bloqueado: true, credito: 0), texto);
      // Va antes del total contra el disponible y de no conocerlo.
      expect(
        motivo(
          resumen: resumenDe(cantidad: 2),
          opciones: aCredito,
          bloqueado: true,
          credito: 99999,
        ),
        texto,
      );
      expect(motivo(opciones: aCredito, bloqueado: true, credito: null), texto);
    });

    test('el bloqueo por deuda vencida va después de vacío, problemas y '
        'dirección', () {
      const aCredito = OpcionesPedido(condicion: CondicionPago.credito);
      expect(
        motivo(
          resumen: resumenDe(cantidad: 0),
          opciones: aCredito,
          bloqueado: true,
        ),
        'Tu carrito está vacío.',
      );
      expect(
        motivo(
          resumen: resumenDe(conProblema: true),
          opciones: aCredito,
          bloqueado: true,
        ),
        'Corrige los productos marcados para continuar.',
      );
      expect(
        motivo(
          bodegaDada: bodega(direccion: null),
          opciones: aCredito,
          bloqueado: true,
        ),
        'Agrega la dirección de tu negocio para pedir con reparto.',
      );
    });

    test('el bloqueo por deuda vencida no afecta al contado', () {
      expect(motivo(bloqueado: true, credito: 0), isNull);
    });

    test('contado ignora el crédito', () {
      expect(motivo(credito: 0), isNull);
      expect(motivo(credito: null), isNull);
    });
  });

  group('normalizarOpciones', () {
    const aCredito = OpcionesPedido(
      condicion: CondicionPago.credito,
      metodo: MetodoPago.transferencia,
      nota: 'hola',
    );

    test('sin crédito habilitado pasa a contado y conserva el resto', () {
      final normalizadas = normalizarOpciones(
        aCredito,
        creditoHabilitado: false,
      );

      expect(normalizadas.condicion, CondicionPago.contado);
      expect(normalizadas.metodo, MetodoPago.transferencia);
      expect(normalizadas.nota, 'hola');
    });

    test('con crédito habilitado no cambia nada', () {
      expect(normalizarOpciones(aCredito, creditoHabilitado: true), aCredito);
    });

    test('con un producto solo contado en el carrito pasa a contado', () {
      final normalizadas = normalizarOpciones(
        aCredito,
        creditoHabilitado: true,
        hayProductosSoloContado: true,
      );

      expect(normalizadas.condicion, CondicionPago.contado);
      expect(normalizadas.metodo, MetodoPago.transferencia);
      expect(normalizadas.nota, 'hola');
    });

    test('al contado no cambia nada, haya o no crédito', () {
      const contado = OpcionesPedido();
      expect(normalizarOpciones(contado, creditoHabilitado: false), contado);
      expect(normalizarOpciones(contado, creditoHabilitado: true), contado);
    });
  });

  group('comprobante de pago', () {
    const yape = OpcionesPedido(
      despacho: DespachoPedido.recojo,
      metodo: MetodoPago.billeteraDigital,
    );

    test('se exige al contado con Yape/Plin o transferencia', () {
      expect(exigeComprobante(yape, totalCentimos: 1000), isTrue);
      expect(
        exigeComprobante(
          yape.copyWith(metodo: MetodoPago.transferencia),
          totalCentimos: 1000,
        ),
        isTrue,
      );
    });

    test('no se exige en efectivo, a crédito ni con total 0', () {
      expect(
        exigeComprobante(
          yape.copyWith(metodo: MetodoPago.efectivo),
          totalCentimos: 1000,
        ),
        isFalse,
      );
      expect(
        exigeComprobante(
          yape.copyWith(condicion: CondicionPago.credito),
          totalCentimos: 1000,
        ),
        isFalse,
      );
      expect(exigeComprobante(yape, totalCentimos: 0), isFalse);
    });

    test('sin comprobante no se puede confirmar; con él, sí', () {
      expect(
        motivoBloqueo(
          resumen: resumenDe(),
          opciones: yape,
          bodega: bodega(),
          creditoDisponible: null,
          creditoBloqueado: false,
        ),
        'Adjunta el comprobante de tu pago para enviar el pedido.',
      );
      expect(
        motivoBloqueo(
          resumen: resumenDe(),
          opciones: yape.copyWith(comprobanteRuta: 'd1/cn-d1/pago.jpg'),
          bodega: bodega(),
          creditoDisponible: null,
          creditoBloqueado: false,
        ),
        isNull,
      );
    });

    test('a crédito se confirma sin comprobante', () {
      expect(
        motivoBloqueo(
          resumen: resumenDe(),
          opciones: yape.copyWith(condicion: CondicionPago.credito),
          bodega: bodega(credito: true, limite: 100000),
          creditoDisponible: 100000,
          creditoBloqueado: false,
        ),
        isNull,
      );
    });

    test('solo viaja si el pedido lo necesita', () {
      final adjunto = yape.copyWith(comprobanteRuta: 'd1/cn-d1/pago.jpg');
      expect(
        comprobanteParaEnviar(adjunto, totalCentimos: 1000),
        'd1/cn-d1/pago.jpg',
      );
      expect(
        comprobanteParaEnviar(
          adjunto.copyWith(metodo: MetodoPago.efectivo),
          totalCentimos: 1000,
        ),
        isNull,
      );
      expect(
        comprobanteParaEnviar(
          adjunto.copyWith(condicion: CondicionPago.credito),
          totalCentimos: 1000,
        ),
        isNull,
      );
    });
  });

  group('dirección de entrega', () {
    final almacen = direccionDePrueba('dir-1');

    test('la elegida manda sobre la del negocio', () {
      expect(
        direccionDeEntrega(const OpcionesPedido(), bodega()),
        'Av. Los Olivos 123',
      );
      expect(
        direccionDeEntrega(OpcionesPedido(direccion: almacen), bodega()),
        'Jr. Unión 456, Comas',
      );
      expect(
        direccionDeEntrega(const OpcionesPedido(), bodega(direccion: '  ')),
        isNull,
      );
    });

    test('con una dirección elegida se pide con reparto aunque el negocio no '
        'tenga la suya', () {
      expect(
        motivoBloqueo(
          resumen: resumenDe(),
          opciones: OpcionesPedido(direccion: almacen),
          bodega: bodega(direccion: null),
          creditoDisponible: null,
          creditoBloqueado: false,
        ),
        isNull,
      );
    });

    test('copyWith conserva, cambia y quita la dirección y el comprobante', () {
      final opciones = OpcionesPedido(
        direccion: almacen,
        comprobanteRuta: 'ruta',
      );
      final igual = opciones.copyWith(nota: 'hola');
      expect(igual.direccion, almacen);
      expect(igual.comprobanteRuta, 'ruta');
      final sin = opciones.copyWith(direccion: null, comprobanteRuta: null);
      expect(sin.direccion, isNull);
      expect(sin.comprobanteRuta, isNull);
      expect(opciones == opciones.copyWith(), isTrue);
      expect(opciones == sin, isFalse);
    });
  });
}
