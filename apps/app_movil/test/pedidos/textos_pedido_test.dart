import 'package:app_movil/src/features/pedidos/domain/textos_pedido.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fabricas_linea_tiempo.dart';

void main() {
  test('etiquetas de estado para la bodega', () {
    expect(
      {for (final e in EstadoPedido.values) e: etiquetaEstadoPedido(e)},
      {
        EstadoPedido.recibido: 'Pendiente',
        EstadoPedido.confirmado: 'Confirmado',
        EstadoPedido.enCamino: 'En camino',
        EstadoPedido.listoRecojo: 'Listo para recoger',
        EstadoPedido.entregado: 'Entregado',
        EstadoPedido.cancelado: 'Cancelado',
      },
    );
  });

  group('textoEntrega', () {
    test('reparto con dirección', () {
      expect(
        textoEntrega(pedidoConEventos(direccion: 'Av. Los Olivos 123')),
        'Reparto a Av. Los Olivos 123',
      );
    });

    test('reparto sin dirección (nula o en blanco)', () {
      expect(textoEntrega(pedidoConEventos(direccion: null)), 'Reparto');
      expect(textoEntrega(pedidoConEventos(direccion: '  ')), 'Reparto');
    });

    test('recojo', () {
      expect(
        textoEntrega(pedidoConEventos(despacho: DespachoPedido.recojo)),
        'Recojo en tienda',
      );
    });
  });

  group('textoPago', () {
    test('contado con cada método', () {
      expect(textoPago(pedidoConEventos()), 'Contado · Efectivo');
      expect(
        textoPago(pedidoConEventos(metodo: MetodoPago.billeteraDigital)),
        'Contado · Yape / Plin',
      );
      expect(
        textoPago(pedidoConEventos(metodo: MetodoPago.transferencia)),
        'Contado · Transferencia',
      );
    });

    test('crédito con método', () {
      expect(
        textoPago(pedidoConEventos(condicion: CondicionPago.credito)),
        'Crédito · Efectivo',
      );
    });

    test('sin método: solo la condición', () {
      expect(textoPago(pedidoConEventos(metodo: null)), 'Contado');
      expect(
        textoPago(
          pedidoConEventos(condicion: CondicionPago.credito, metodo: null),
        ),
        'Crédito',
      );
    });
  });

  test('unidadesDe suma las cantidades', () {
    expect(unidadesDe(pedidoConEventos()), 0);
    expect(
      unidadesDe(
        pedidoConEventos(
          items: [itemPedido('a', cantidad: 2), itemPedido('b', cantidad: 5)],
        ),
      ),
      7,
    );
  });

  test('etiquetaEstadoPago para los tres estados', () {
    expect(
      {for (final e in EstadoPago.values) e: etiquetaEstadoPago(e)},
      {
        EstadoPago.pendiente: 'Pendiente',
        EstadoPago.parcial: 'Pago parcial',
        EstadoPago.pagado: 'Pagado',
      },
    );
  });
}
