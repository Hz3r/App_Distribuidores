import 'package:app_movil/src/features/pedidos/data/pedidos_repositorio_supabase.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('los parámetros de crear_pedido van en snake_case, sin cliente', () {
    final parametros = parametrosCrearPedido(
      distribuidorId: 'd1',
      items: const [(presentacionId: 'pr1', cantidad: 2)],
      claveIdempotencia: 'clave',
      despacho: DespachoPedido.recojo,
      condicion: CondicionPago.credito,
      metodo: MetodoPago.billeteraDigital,
      nota: 'Dejar en la puerta',
    );

    expect(parametros, {
      'p_distribuidor_id': 'd1',
      'p_items': [
        {'presentacion_id': 'pr1', 'cantidad': 2},
      ],
      'p_clave_idempotencia': 'clave',
      'p_despacho': 'recojo',
      'p_condicion_pago': 'credito',
      'p_metodo_pago': 'billetera_digital',
      'p_nota': 'Dejar en la puerta',
    });
    expect(parametros.containsKey('p_cliente_id'), isFalse);
  });

  test('una nota en blanco se envía como null', () {
    for (final nota in [null, '', '   ']) {
      expect(
        parametrosCrearPedido(
          distribuidorId: 'd1',
          items: const [(presentacionId: 'pr1', cantidad: 1)],
          claveIdempotencia: 'c',
          despacho: DespachoPedido.reparto,
          condicion: CondicionPago.contado,
          metodo: MetodoPago.transferencia,
          nota: nota,
        )['p_nota'],
        isNull,
        reason: '"$nota"',
      );
    }
  });

  test('metodo transferencia y efectivo en snake_case', () {
    String metodo(MetodoPago m) =>
        parametrosCrearPedido(
              distribuidorId: 'd1',
              items: const [(presentacionId: 'pr1', cantidad: 1)],
              claveIdempotencia: 'c',
              despacho: DespachoPedido.reparto,
              condicion: CondicionPago.contado,
              metodo: m,
            )['p_metodo_pago']!
            as String;
    expect(metodo(MetodoPago.efectivo), 'efectivo');
    expect(metodo(MetodoPago.transferencia), 'transferencia');
  });

  test('cancelar usa cambiar_estado_pedido con el motivo como nota', () {
    expect(
      parametrosCancelarPedido(pedidoId: 'ped-1', motivo: '  Me equivoqué '),
      {
        'p_pedido_id': 'ped-1',
        'p_estado': 'cancelado',
        'p_nota': 'Me equivoqué',
      },
    );
  });

  test('los estados se escriben como en la base', () {
    expect(
      {for (final e in EstadoPedido.values) e: valorEstadoPedido(e)},
      {
        EstadoPedido.recibido: 'recibido',
        EstadoPedido.confirmado: 'confirmado',
        EstadoPedido.enCamino: 'en_camino',
        EstadoPedido.listoRecojo: 'listo_recojo',
        EstadoPedido.entregado: 'entregado',
        EstadoPedido.cancelado: 'cancelado',
      },
    );
  });

  test('la dirección elegida y el comprobante viajan solo si existen', () {
    Map<String, dynamic> parametros({String? direccion, String? comprobante}) =>
        parametrosCrearPedido(
          distribuidorId: 'd1',
          items: const [(presentacionId: 'pr1', cantidad: 1)],
          claveIdempotencia: 'c',
          despacho: DespachoPedido.reparto,
          condicion: CondicionPago.contado,
          metodo: MetodoPago.billeteraDigital,
          direccionEntregaId: direccion,
          comprobanteRuta: comprobante,
        );

    final sin = parametros();
    expect(sin.containsKey('p_direccion_entrega_id'), isFalse);
    expect(sin.containsKey('p_comprobante_ruta'), isFalse);

    final con = parametros(direccion: 'dir-1', comprobante: 'd1/b1/pago.jpg');
    expect(con['p_direccion_entrega_id'], 'dir-1');
    expect(con['p_comprobante_ruta'], 'd1/b1/pago.jpg');
  });
}
