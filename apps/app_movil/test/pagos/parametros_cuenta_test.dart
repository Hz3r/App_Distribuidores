import 'package:app_movil/src/features/pagos/data/cuenta_repositorio_supabase.dart';
import 'package:flutter_test/flutter_test.dart';

/// Los dobles de los repositorios no detectan un nombre de columna
/// equivocado: estas pruebas fijan lo que cada lectura pide a la base.
void main() {
  test(
    'pedidos con saldo: bodega, sin cancelados, con saldo, orden estable',
    () {
      final consulta = consultaPedidosConSaldo(
        distribuidorId: 'd1',
        clienteId: 'cn-d1',
      );

      expect(consulta.tabla, 'pedidos');
      expect(consulta.columnas, '*');
      expect(consulta.igual, {'distribuidor_id': 'd1', 'cliente_id': 'cn-d1'});
      expect(consulta.distinto, {'estado': 'cancelado'});
      expect(consulta.mayorQue, {'saldo_pendiente_centimos': 0});
      expect(consulta.orden, [
        (columna: 'creado_en', ascendente: true),
        (columna: 'id', ascendente: true),
      ]);
    },
  );

  test('pedidos con saldo se leen de a 1000', () {
    expect(tamanoLecturaPedidosConSaldo, 1000);
  });

  test('pagos: bodega, con el número del pedido, del más reciente al más '
      'antiguo', () {
    final consulta = consultaPagos(distribuidorId: 'd1', clienteId: 'cn-d1');

    expect(consulta.tabla, 'pagos');
    expect(consulta.columnas, '*, pedido:pedidos(numero)');
    expect(consulta.igual, {'distribuidor_id': 'd1', 'cliente_id': 'cn-d1'});
    expect(consulta.distinto, isEmpty);
    expect(consulta.mayorQue, isEmpty);
    expect(consulta.orden, [
      (columna: 'creado_en', ascendente: false),
      (columna: 'id', ascendente: false),
    ]);
  });

  test('el rango de una página de pagos es inclusivo', () {
    expect(rangoDePagina(0, 30), (0, 29));
    expect(rangoDePagina(30, 30), (30, 59));
  });

  test('pagos de un pedido: distribuidor y pedido, del más antiguo al más '
      'reciente', () {
    final consulta = consultaPagosDePedido(
      distribuidorId: 'd1',
      pedidoId: 'ped-1',
    );

    expect(consulta.tabla, 'pagos');
    expect(consulta.columnas, '*');
    expect(consulta.igual, {'distribuidor_id': 'd1', 'pedido_id': 'ped-1'});
    expect(consulta.distinto, isEmpty);
    expect(consulta.mayorQue, isEmpty);
    expect(consulta.orden, [
      (columna: 'creado_en', ascendente: true),
      (columna: 'id', ascendente: true),
    ]);
  });
}
