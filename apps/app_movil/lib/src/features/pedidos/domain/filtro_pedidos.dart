import 'package:core/core.dart';

/// Filtro de "Mis pedidos": agrupa los estados del pedido como los entiende
/// la bodega.
enum FiltroPedidos {
  todos('Todos', null),
  pendientes('Pendientes', {EstadoPedido.recibido, EstadoPedido.confirmado}),
  enCamino('En camino', {EstadoPedido.enCamino, EstadoPedido.listoRecojo}),
  entregados('Entregados', {EstadoPedido.entregado}),
  cancelados('Cancelados', {EstadoPedido.cancelado});

  const FiltroPedidos(this.etiqueta, this.estados);

  final String etiqueta;

  /// Estados que incluye; `null` en [todos]: sin filtro.
  final Set<EstadoPedido>? estados;
}
