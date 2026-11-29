import 'package:app_movil/src/features/pedidos/domain/filtro_pedidos.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('las etiquetas de los filtros', () {
    expect(
      {for (final f in FiltroPedidos.values) f: f.etiqueta},
      {
        FiltroPedidos.todos: 'Todos',
        FiltroPedidos.pendientes: 'Pendientes',
        FiltroPedidos.enCamino: 'En camino',
        FiltroPedidos.entregados: 'Entregados',
        FiltroPedidos.cancelados: 'Cancelados',
      },
    );
  });

  test('los estados de cada filtro; Todos no filtra', () {
    expect(
      {for (final f in FiltroPedidos.values) f: f.estados},
      {
        FiltroPedidos.todos: null,
        FiltroPedidos.pendientes: {
          EstadoPedido.recibido,
          EstadoPedido.confirmado,
        },
        FiltroPedidos.enCamino: {
          EstadoPedido.enCamino,
          EstadoPedido.listoRecojo,
        },
        FiltroPedidos.entregados: {EstadoPedido.entregado},
        FiltroPedidos.cancelados: {EstadoPedido.cancelado},
      },
    );
  });

  test('cada estado cae en exactamente un filtro', () {
    for (final estado in EstadoPedido.values) {
      final filtros = [
        for (final f in FiltroPedidos.values)
          if (f.estados?.contains(estado) ?? false) f,
      ];
      expect(filtros, hasLength(1), reason: '$estado');
    }
  });
}
