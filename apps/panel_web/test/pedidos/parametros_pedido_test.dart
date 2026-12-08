import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:panel_web/src/features/pedidos/data/pedidos_repositorio_supabase.dart';
import 'package:panel_web/src/features/pedidos/domain/pedidos_repositorio.dart';

NuevoPedido pedidoPara({String? direccionEntregaId}) => NuevoPedido(
  clienteId: 'c1',
  lineas: const [LineaPedido(presentacionId: 'caja', cantidad: 2)],
  condicionPago: CondicionPago.contado,
  claveIdempotencia: 'clave-1',
  nota: '  Tocar el timbre  ',
  direccionEntregaId: direccionEntregaId,
);

void main() {
  test('crear_pedido lleva la dirección elegida', () {
    final parametros = parametrosCrearPedido(
      'd1',
      pedidoPara(direccionEntregaId: 'dir1'),
    );

    expect(parametros['p_direccion_entrega_id'], 'dir1');
  });

  test('sin dirección elegida no viaja ese parámetro: la base usa la del '
      'negocio', () {
    final parametros = parametrosCrearPedido('d1', pedidoPara());

    expect(parametros.containsKey('p_direccion_entrega_id'), isFalse);
    expect(parametros, {
      'p_distribuidor_id': 'd1',
      'p_items': [
        {'presentacion_id': 'caja', 'cantidad': 2},
      ],
      'p_clave_idempotencia': 'clave-1',
      'p_despacho': 'reparto',
      'p_condicion_pago': 'contado',
      'p_cliente_id': 'c1',
      'p_metodo_pago': null,
      'p_nota': 'Tocar el timbre',
    });
  });
}
