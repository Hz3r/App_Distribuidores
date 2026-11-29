import 'package:core/core.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/cuenta_repositorio.dart';

/// Lo que una lectura pide a la base: tabla, columnas, filtros y orden. Se
/// arma en funciones aparte para que una prueba fije los nombres de columna,
/// que un doble del repositorio no puede comprobar.
@visibleForTesting
typedef ConsultaCuenta = ({
  String tabla,
  String columnas,
  Map<String, Object> igual,
  Map<String, Object> distinto,
  Map<String, num> mayorQue,
  List<({String columna, bool ascendente})> orden,
});

/// Filas por lectura de los pedidos con saldo: el máximo de PostgREST.
@visibleForTesting
const tamanoLecturaPedidosConSaldo = 1000;

/// `pedidos` de la bodega con saldo y sin cancelar, en un orden estable.
@visibleForTesting
ConsultaCuenta consultaPedidosConSaldo({
  required String distribuidorId,
  required String clienteId,
}) => (
  tabla: 'pedidos',
  columnas: '*',
  igual: {'distribuidor_id': distribuidorId, 'cliente_id': clienteId},
  distinto: {'estado': 'cancelado'},
  mayorQue: {'saldo_pendiente_centimos': 0},
  orden: [
    (columna: 'creado_en', ascendente: true),
    (columna: 'id', ascendente: true),
  ],
);

/// `pagos` de la bodega, del más reciente al más antiguo, con el número del
/// pedido embebido como `pedido`.
@visibleForTesting
ConsultaCuenta consultaPagos({
  required String distribuidorId,
  required String clienteId,
}) => (
  tabla: 'pagos',
  columnas: '*, pedido:pedidos(numero)',
  igual: {'distribuidor_id': distribuidorId, 'cliente_id': clienteId},
  distinto: const {},
  mayorQue: const {},
  orden: [
    (columna: 'creado_en', ascendente: false),
    (columna: 'id', ascendente: false),
  ],
);

/// `pagos` de un pedido, del más antiguo al más reciente.
@visibleForTesting
ConsultaCuenta consultaPagosDePedido({
  required String distribuidorId,
  required String pedidoId,
}) => (
  tabla: 'pagos',
  columnas: '*',
  igual: {'distribuidor_id': distribuidorId, 'pedido_id': pedidoId},
  distinto: const {},
  mayorQue: const {},
  orden: [
    (columna: 'creado_en', ascendente: true),
    (columna: 'id', ascendente: true),
  ],
);

/// Los extremos (inclusivos) de `range` para [cantidad] filas desde la
/// [desde]-ésima.
@visibleForTesting
(int, int) rangoDePagina(int desde, int cantidad) =>
    (desde, desde + cantidad - 1);

/// [CuentaRepositorio] sobre Supabase: lee `pedidos` y `pagos`. La RLS ya
/// limita a la bodega a lo suyo; igual se filtra por distribuidor y bodega.
class CuentaRepositorioSupabase implements CuentaRepositorio {
  CuentaRepositorioSupabase(this._cliente);

  final SupabaseClient _cliente;

  /// Aplica [consulta] y pide las filas de [inicio] a [fin], inclusive; sin
  /// [inicio] y [fin], todas las que devuelva la base.
  Future<List<Map<String, dynamic>>> _leer(
    ConsultaCuenta consulta, {
    int? inicio,
    int? fin,
  }) async {
    var filtrada = _cliente.from(consulta.tabla).select(consulta.columnas);
    for (final MapEntry(:key, :value) in consulta.igual.entries) {
      filtrada = filtrada.eq(key, value);
    }
    for (final MapEntry(:key, :value) in consulta.distinto.entries) {
      filtrada = filtrada.neq(key, value);
    }
    for (final MapEntry(:key, :value) in consulta.mayorQue.entries) {
      filtrada = filtrada.gt(key, value);
    }
    PostgrestTransformBuilder<PostgrestList> ordenada = filtrada;
    for (final o in consulta.orden) {
      ordenada = ordenada.order(o.columna, ascending: o.ascendente);
    }
    if (inicio == null || fin == null) return await ordenada;
    return await ordenada.range(inicio, fin);
  }

  @override
  Future<List<Pedido>> pedidosConSaldo({
    required String distribuidorId,
    required String clienteId,
  }) async {
    final consulta = consultaPedidosConSaldo(
      distribuidorId: distribuidorId,
      clienteId: clienteId,
    );
    final pedidos = <Pedido>[];
    // Una bodega puede tener más de 1000 pedidos con saldo: se lee por
    // páginas, con un orden estable, hasta una página incompleta.
    for (var inicio = 0; ; inicio += tamanoLecturaPedidosConSaldo) {
      final filas = await _leer(
        consulta,
        inicio: inicio,
        fin: inicio + tamanoLecturaPedidosConSaldo - 1,
      );
      pedidos.addAll(filas.map(Pedido.fromJson));
      if (filas.length < tamanoLecturaPedidosConSaldo) return pedidos;
    }
  }

  @override
  Future<List<PagoRecibido>> pagos({
    required String distribuidorId,
    required String clienteId,
    required int desde,
    int cantidad = tamanoPaginaPagos,
  }) async {
    final (inicio, fin) = rangoDePagina(desde, cantidad);
    final filas = await _leer(
      consultaPagos(distribuidorId: distribuidorId, clienteId: clienteId),
      inicio: inicio,
      fin: fin,
    );
    return filas.map(_pagoRecibido).toList();
  }

  @override
  Future<List<Pago>> pagosDePedido({
    required String distribuidorId,
    required String pedidoId,
  }) async {
    final filas = await _leer(
      consultaPagosDePedido(distribuidorId: distribuidorId, pedidoId: pedidoId),
    );
    return filas.map(Pago.fromJson).toList();
  }
}

PagoRecibido _pagoRecibido(Map<String, dynamic> fila) {
  final numero = (fila['pedido'] as Map<String, dynamic>?)?['numero'];
  if (numero is! num) {
    throw FormatException('El pago ${fila['id']} llegó sin número de pedido.');
  }
  return (pago: Pago.fromJson(fila), numeroPedido: numero.toInt());
}
