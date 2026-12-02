import 'dart:typed_data';

import 'package:app_movil/src/features/comprobantes/data/comprobantes_repositorio_supabase.dart';
import 'package:app_movil/src/features/comprobantes/domain/aviso_pago.dart';
import 'package:app_movil/src/features/comprobantes/domain/foto_comprobante.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../pedidos/fabricas_linea_tiempo.dart';
import 'dobles_comprobantes.dart';

void main() {
  group('puedeAvisarPago', () {
    test('con saldo, sin cancelar y sin otro aviso en revisión', () {
      expect(puedeAvisarPago(pedidoConEventos(), const []), isTrue);
      // Uno rechazado o confirmado no impide enviar otro.
      expect(
        puedeAvisarPago(pedidoConEventos(), [
          comprobanteDePrueba('a', estado: EstadoComprobante.rechazado),
          comprobanteDePrueba('b', estado: EstadoComprobante.aprobado),
        ]),
        isTrue,
      );
    });

    test('no si ya hay uno en revisión, está pagado o cancelado', () {
      expect(
        puedeAvisarPago(pedidoConEventos(), [comprobanteDePrueba('a')]),
        isFalse,
      );
      expect(
        puedeAvisarPago(
          pedidoConEventos().copyWith(saldoPendienteCentimos: 0),
          const [],
        ),
        isFalse,
      );
      expect(
        puedeAvisarPago(
          pedidoConEventos(estado: EstadoPedido.cancelado),
          const [],
        ),
        isFalse,
      );
    });
  });

  test('se propone el método con que pidió, nunca efectivo', () {
    expect(
      metodoSugerido(pedidoConEventos(metodo: MetodoPago.transferencia)),
      MetodoPago.transferencia,
    );
    expect(
      metodoSugerido(pedidoConEventos(metodo: MetodoPago.efectivo)),
      MetodoPago.billeteraDigital,
    );
    expect(
      metodoSugerido(pedidoConEventos(metodo: null)),
      MetodoPago.billeteraDigital,
    );
    expect(metodosConComprobante, isNot(contains(MetodoPago.efectivo)));
  });

  group('monto', () {
    test('lee soles con punto o coma, sin pasar por decimales', () {
      expect(montoEnCentimos('62.90'), 6290);
      expect(montoEnCentimos('62,9'), 6290);
      expect(montoEnCentimos(' S/ 152.90 '), 15290);
      expect(montoEnCentimos('100'), 10000);
      expect(montoEnCentimos('0.07'), 7);
    });

    test('rechaza lo que no es un monto', () {
      for (final texto in ['', 'abc', '-5', '1.234', '1.2.3', '12,345.6']) {
        expect(montoEnCentimos(texto), isNull, reason: texto);
      }
    });

    test('para editar va sin símbolo y con dos decimales', () {
      expect(montoEditable(15290), '152.90');
      expect(montoEditable(5), '0.05');
      expect(montoEnCentimos(montoEditable(15290)), 15290);
    });

    test('vale si es mayor a cero y no pasa de lo que falta', () {
      expect(errorDeMonto('152.90', saldoCentimos: 15290), isNull);
      expect(errorDeMonto('50', saldoCentimos: 15290), isNull);
      expect(
        errorDeMonto('152.91', saldoCentimos: 15290),
        'Lo que falta pagar es S/ 152.90.',
      );
      expect(
        errorDeMonto('0', saldoCentimos: 15290),
        'Escribe cuánto pagaste.',
      );
      expect(errorDeMonto('', saldoCentimos: 15290), 'Escribe cuánto pagaste.');
    });
  });

  group('fallos del envío', () {
    PostgrestException rechazo(String codigo) =>
        PostgrestException(message: 'x', code: codigo);

    test('cada rechazo de la base se explica', () {
      expect(mensajeDeEnvio(rechazo('P0006')), contains('ya no admite'));
      expect(mensajeDeEnvio(rechazo('22023')), contains('lo que falta pagar'));
      expect(mensajeDeEnvio(rechazo('42501')), contains('no puede avisar'));
      expect(mensajeDeEnvio(rechazo('P0002')), contains('no puede avisar'));
    });

    test('sin respuesta de la base, pide revisar la conexión', () {
      expect(mensajeDeEnvio(Exception('red')), mensajeEnvioSinConexion);
      expect(mensajeDeEnvio(rechazo('XX000')), mensajeEnvioSinConexion);
    });

    test('solo P0006 dice que el pedido cambió', () {
      expect(esPedidoQueCambio(rechazo('P0006')), isTrue);
      expect(esPedidoQueCambio(rechazo('22023')), isFalse);
      expect(esPedidoQueCambio(Exception('red')), isFalse);
    });
  });

  group('foto', () {
    final bytes = Uint8List.fromList([1, 2, 3]);

    test('acepta JPG, PNG y WebP, por tipo o por nombre', () {
      expect(
        fotoDesdeArchivo(nombre: 'IMG_1.JPG', bytes: bytes).extension,
        'jpg',
      );
      expect(
        fotoDesdeArchivo(nombre: 'captura.jpeg', bytes: bytes).tipoContenido,
        'image/jpeg',
      );
      expect(
        fotoDesdeArchivo(nombre: 'yape.png', bytes: bytes).tipoContenido,
        'image/png',
      );
      // El tipo manda sobre el nombre (hay galerías que no ponen extensión).
      expect(
        fotoDesdeArchivo(
          nombre: 'image_picker_123',
          tipoContenido: 'image/webp',
          bytes: bytes,
        ).tipoContenido,
        'image/webp',
      );
    });

    test('rechaza otros formatos, la vacía y la que pesa más de 5 MB', () {
      expect(
        () => fotoDesdeArchivo(nombre: 'recibo.pdf', bytes: bytes),
        throwsA(isA<FotoNoValida>()),
      );
      expect(
        () => fotoDesdeArchivo(nombre: 'foto.heic', bytes: bytes),
        throwsA(isA<FotoNoValida>()),
      );
      expect(
        () => fotoDesdeArchivo(nombre: 'foto.jpg', bytes: Uint8List(0)),
        throwsA(isA<FotoNoValida>()),
      );
      expect(
        () => fotoDesdeArchivo(
          nombre: 'foto.jpg',
          bytes: Uint8List(maxBytesFoto + 1),
        ),
        throwsA(isA<FotoNoValida>()),
      );
      expect(
        fotoDesdeArchivo(
          nombre: 'foto.jpg',
          bytes: Uint8List(maxBytesFoto),
        ).extension,
        'jpg',
      );
    });
  });

  group('lo que se manda a la base', () {
    test('la foto va a la carpeta de la bodega', () {
      expect(
        rutaDeFoto(
          distribuidorId: 'd1',
          clienteId: 'cn-d1',
          nombre: 'abc',
          extension: 'png',
        ),
        'd1/cn-d1/abc.png',
      );
    });

    test(
      'parámetros de enviar_comprobante_pago, con los valores de la base',
      () {
        expect(
          parametrosEnviarComprobante(
            pedidoId: 'ped-1',
            montoCentimos: 10000,
            metodo: MetodoPago.billeteraDigital,
            imagenRuta: 'd1/cn-d1/abc.png',
            numeroOperacion: '  00123  ',
          ),
          {
            'p_pedido_id': 'ped-1',
            'p_monto_centimos': 10000,
            'p_metodo': 'billetera_digital',
            'p_imagen_ruta': 'd1/cn-d1/abc.png',
            'p_numero_operacion': '00123',
          },
        );
      },
    );

    test('el número de operación en blanco va como null', () {
      final parametros = parametrosEnviarComprobante(
        pedidoId: 'ped-1',
        montoCentimos: 10000,
        metodo: MetodoPago.transferencia,
        imagenRuta: 'd1/cn-d1/abc.png',
        numeroOperacion: '   ',
      );

      expect(parametros['p_numero_operacion'], isNull);
      expect(parametros['p_metodo'], 'transferencia');
    });
  });

  test('cada estado del comprobante tiene su texto', () {
    expect(EstadoComprobante.values.map(etiquetaEstadoComprobante), [
      'En revisión',
      'Pago confirmado',
      'Rechazado',
    ]);
  });
}
