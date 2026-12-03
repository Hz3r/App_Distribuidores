import 'dart:developer' as developer;

import 'package:core/core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/comprobantes.dart';
import '../domain/flujo_pedido.dart';
import '../domain/pedidos_repositorio.dart';

/// [PedidosRepositorio] sobre Supabase. Lee con `select` y escribe solo con
/// las funciones del contrato (sección 3), pasando los parámetros por nombre.
class PedidosRepositorioSupabase implements PedidosRepositorio {
  PedidosRepositorioSupabase(this._cliente);

  final SupabaseClient _cliente;

  // `order` de supabase-dart ordena de mayor a menor si no se le dice.

  /// Líneas y eventos: lo que necesita la lista y el detalle.
  static const _conDetalle =
      '*, items:pedido_items(*), eventos:pedido_eventos(*)';

  List<String> _estadosDe(GrupoPedidos grupo) => [
    for (final estado in estadosDe(grupo)) _estado(estado),
  ];

  @override
  Future<Map<GrupoPedidos, int>> contarPorGrupo(String distribuidorId) {
    return _intentar(() async {
      // Un conteo por etapa: la base de datos cuenta y no manda filas.
      final cuentas = await Future.wait([
        for (final grupo in GrupoPedidos.values)
          _cliente
              .from('pedidos')
              .count(CountOption.exact)
              .eq('distribuidor_id', distribuidorId)
              .inFilter('estado', _estadosDe(grupo)),
      ]);
      return {
        for (final (i, grupo) in GrupoPedidos.values.indexed) grupo: cuentas[i],
      };
    });
  }

  @override
  Future<PaginaPedidos> listarPagina(
    String distribuidorId, {
    required GrupoPedidos grupo,
    required int desde,
    required int cantidad,
    BusquedaPedidos? busqueda,
  }) {
    return _intentar(() async {
      if (busqueda != null && busqueda.sinCoincidencias) {
        return const PaginaPedidos([], hayMas: false);
      }
      var consulta = _cliente
          .from('pedidos')
          .select(_conDetalle)
          .eq('distribuidor_id', distribuidorId)
          .inFilter('estado', _estadosDe(grupo));
      if (busqueda != null) {
        consulta = consulta.or(
          [
            if (busqueda.numero case final numero?) 'numero.eq.$numero',
            if (busqueda.clienteIds.isNotEmpty)
              'cliente_id.in.(${busqueda.clienteIds.join(',')})',
          ].join(','),
        );
      }
      // Se pide uno de más para saber si queda otra página. El id desempata
      // pedidos del mismo instante, así no se repiten ni se pierden.
      final filas = await consulta
          .order('creado_en', ascending: false)
          .order('id', ascending: false)
          .range(desde, desde + cantidad);
      return PaginaPedidos([
        for (final fila in filas.take(cantidad))
          _ordenado(Pedido.fromJson(fila)),
      ], hayMas: filas.length > cantidad);
    });
  }

  @override
  Future<Pedido?> leerPedido(String pedidoId) {
    return _intentar(() async {
      final fila = await _cliente
          .from('pedidos')
          .select(_conDetalle)
          .eq('id', pedidoId)
          .maybeSingle();
      return fila == null ? null : _ordenado(Pedido.fromJson(fila));
    });
  }

  @override
  Future<List<Pedido>> listarPedidosDesde(
    String distribuidorId,
    DateTime desde,
  ) {
    return _intentar(
      () => _porPaginas(
        (inicio, fin) => _cliente
            .from('pedidos')
            .select()
            .eq('distribuidor_id', distribuidorId)
            .gte('creado_en', desde.toUtc().toIso8601String())
            .order('creado_en', ascending: false)
            .order('id', ascending: false)
            .range(inicio, fin),
      ),
    );
  }

  /// Filas por página; igual al tope de filas por consulta de la API.
  static const _pagina = 1000;
  static const _maximoPaginas = 10;

  @override
  Future<List<Pedido>> listarPedidosEntre(
    String distribuidorId,
    DateTime desde,
    DateTime hasta,
  ) {
    return _intentar(() async {
      final pedidos = <Pedido>[];
      for (var pagina = 0; pagina < _maximoPaginas; pagina++) {
        final inicio = pagina * _pagina;
        final filas = await _cliente
            .from('pedidos')
            .select('*, items:pedido_items(*)')
            .eq('distribuidor_id', distribuidorId)
            .gte('creado_en', desde.toUtc().toIso8601String())
            .lt('creado_en', hasta.toUtc().toIso8601String())
            // El id desempata: sin él, dos pedidos del mismo instante podrían
            // repetirse o perderse entre páginas.
            .order('creado_en', ascending: true)
            .order('id', ascending: true)
            .range(inicio, inicio + _pagina - 1);
        pedidos.addAll(filas.map((f) => _ordenado(Pedido.fromJson(f))));
        if (filas.length < _pagina) break;
      }
      return pedidos;
    });
  }

  @override
  Future<List<Pago>> listarPagos(String pedidoId) {
    return _intentar(() async {
      final filas = await _cliente
          .from('pagos')
          .select()
          .eq('pedido_id', pedidoId)
          .order('creado_en', ascending: true);
      return filas.map(Pago.fromJson).toList();
    });
  }

  @override
  Future<List<Pedido>> listarConSaldo(String distribuidorId) {
    return _intentar(
      () => _porPaginas(
        (inicio, fin) => _cliente
            .from('pedidos')
            .select()
            .eq('distribuidor_id', distribuidorId)
            .neq('estado', 'cancelado')
            .gt('saldo_pendiente_centimos', 0)
            .order('creado_en', ascending: false)
            .order('id', ascending: false)
            .range(inicio, fin),
      ),
    );
  }

  @override
  Future<List<Pedido>> listarPedidosDeCliente(String clienteId) {
    return _intentar(
      () => _porPaginas(
        (inicio, fin) => _cliente
            .from('pedidos')
            .select('*, items:pedido_items(*)')
            .eq('cliente_id', clienteId)
            .order('creado_en', ascending: false)
            .order('id', ascending: false)
            .range(inicio, fin),
      ),
    );
  }

  @override
  Future<List<Pago>> listarPagosDeCliente(
    String clienteId, {
    int limite = 100,
  }) {
    return _intentar(() async {
      final filas = await _cliente
          .from('pagos')
          .select()
          .eq('cliente_id', clienteId)
          .order('creado_en', ascending: false)
          .limit(limite);
      return filas.map(Pago.fromJson).toList();
    });
  }

  /// Junta [consulta] por páginas de [_pagina] filas, hasta [_maximoPaginas]:
  /// la API corta cada respuesta en 1000 filas.
  Future<List<Pedido>> _porPaginas(
    Future<List<Map<String, dynamic>>> Function(int inicio, int fin) consulta,
  ) async {
    final pedidos = <Pedido>[];
    for (var pagina = 0; pagina < _maximoPaginas; pagina++) {
      final inicio = pagina * _pagina;
      final filas = await consulta(inicio, inicio + _pagina - 1);
      pedidos.addAll(filas.map(Pedido.fromJson));
      if (filas.length < _pagina) break;
    }
    return pedidos;
  }

  @override
  Future<String> crearPedido(String distribuidorId, NuevoPedido pedido) {
    return _intentar(() async {
      final id = await _cliente.rpc<String>(
        'crear_pedido',
        params: parametrosCrearPedido(distribuidorId, pedido),
      );
      return id;
    });
  }

  @override
  Future<void> cambiarEstado(
    String pedidoId,
    EstadoPedido estado, {
    String? nota,
  }) {
    return _intentar(() async {
      await _cliente.rpc<void>(
        'cambiar_estado_pedido',
        params: {
          'p_pedido_id': pedidoId,
          'p_estado': _estado(estado),
          'p_nota': _oNulo(nota),
        },
      );
    });
  }

  @override
  Future<void> registrarPago({
    required String pedidoId,
    required int montoCentimos,
    required MetodoPago metodo,
    String? referencia,
  }) {
    return _intentar(() async {
      await _cliente.rpc<void>(
        'registrar_pago',
        params: {
          'p_pedido_id': pedidoId,
          'p_monto_centimos': montoCentimos,
          'p_metodo': _metodo(metodo),
          'p_referencia': _oNulo(referencia),
        },
      );
    });
  }

  @override
  Future<void> anularPago(String pagoId, String motivo) {
    return _intentar(() async {
      await _cliente.rpc<void>(
        'anular_pago',
        params: {'p_pago_id': pagoId, 'p_nota': motivo.trim()},
      );
    });
  }

  /// Segundos que vale la dirección firmada de una foto.
  static const _vigenciaFoto = 3600;
  static const _maximoPorRevisar = 200;

  @override
  Future<List<ComprobantePorRevisar>> listarComprobantesPendientes(
    String distribuidorId,
  ) {
    return _intentar(() async {
      final filas = await _cliente
          .from('comprobantes_pago')
          .select(
            '*, pedido:pedidos!inner(numero, estado, saldo_pendiente_centimos)',
          )
          .eq('distribuidor_id', distribuidorId)
          .eq('estado', 'pendiente')
          .order('creado_en', ascending: true)
          .limit(_maximoPorRevisar);
      return [for (final fila in filas) ?porRevisarDesde(fila)];
    });
  }

  @override
  Future<List<ComprobantePago>> listarComprobantes(String pedidoId) {
    return _intentar(() async {
      final filas = await _cliente
          .from('comprobantes_pago')
          .select()
          .eq('pedido_id', pedidoId)
          .order('creado_en', ascending: false);
      return filas.map(ComprobantePago.fromJson).toList();
    });
  }

  @override
  Future<String> urlComprobante(String imagenRuta) {
    return _intentar(
      () => _cliente.storage
          .from('comprobantes')
          .createSignedUrl(imagenRuta, _vigenciaFoto),
    );
  }

  @override
  Future<void> aprobarComprobante(String comprobanteId, {int? montoCentimos}) {
    return _intentar(() async {
      await _cliente.rpc<void>(
        'aprobar_comprobante_pago',
        params: {
          'p_comprobante_id': comprobanteId,
          'p_monto_centimos': montoCentimos,
        },
      );
    });
  }

  @override
  Future<void> rechazarComprobante(String comprobanteId, String motivo) {
    return _intentar(() async {
      await _cliente.rpc<void>(
        'rechazar_comprobante_pago',
        params: {'p_comprobante_id': comprobanteId, 'p_motivo': motivo.trim()},
      );
    });
  }

  // Valores de los enums tal como están en la BD (snake_case).

  String _estado(EstadoPedido estado) => switch (estado) {
    EstadoPedido.recibido => 'recibido',
    EstadoPedido.confirmado => 'confirmado',
    EstadoPedido.enCamino => 'en_camino',
    EstadoPedido.listoRecojo => 'listo_recojo',
    EstadoPedido.entregado => 'entregado',
    EstadoPedido.cancelado => 'cancelado',
  };

  /// Líneas por nombre de producto y eventos del más antiguo al más nuevo:
  /// las relaciones embebidas llegan sin orden garantizado.
  Pedido _ordenado(Pedido pedido) {
    return pedido.copyWith(
      items: [...pedido.items]
        ..sort((a, b) => a.nombreProducto.compareTo(b.nombreProducto)),
      eventos: [...pedido.eventos]
        ..sort((a, b) => a.creadoEn.compareTo(b.creadoEn)),
    );
  }

  Future<T> _intentar<T>(Future<T> Function() operacion) async {
    try {
      return await operacion();
    } on ErrorPedidos {
      rethrow;
    } on PostgrestException catch (e, st) {
      // Contrato, sección 3, "Códigos de error".
      final motivo = switch (e.code) {
        '42501' => MotivoErrorPedidos.sinPermiso,
        'P0002' => MotivoErrorPedidos.noEncontrado,
        'P0001' => MotivoErrorPedidos.sinDisponibilidad,
        'P0003' => MotivoErrorPedidos.noPuedePedir,
        'P0004' => MotivoErrorPedidos.credito,
        'P0006' => MotivoErrorPedidos.estadoNoPermite,
        '22023' => MotivoErrorPedidos.datoInvalido,
        // La dirección de entrega elegida ya no existe.
        'P0008' => MotivoErrorPedidos.datoInvalido,
        _ => MotivoErrorPedidos.desconocido,
      };
      _registrar(e, st);
      throw ErrorPedidos(motivo, detalle: e.message);
    } catch (e, st) {
      _registrar(e, st);
      throw const ErrorPedidos(MotivoErrorPedidos.desconocido);
    }
  }

  void _registrar(Object error, StackTrace pila) {
    developer.log(
      'Falló una operación de pedidos.',
      name: 'pedidos',
      error: error,
      stackTrace: pila,
    );
  }
}

/// Convierte una fila de `comprobantes_pago` con su pedido embebido
/// (`pedido: {numero, estado, saldo_pendiente_centimos}`). Null si el pedido
/// no vino (no debería pasar: se pide con `!inner`).
ComprobantePorRevisar? porRevisarDesde(Map<String, dynamic> fila) {
  final pedido = fila['pedido'];
  if (pedido is! Map<String, dynamic>) return null;
  final numero = pedido['numero'];
  final saldo = pedido['saldo_pendiente_centimos'];
  final estado = switch (pedido['estado']) {
    'recibido' => EstadoPedido.recibido,
    'confirmado' => EstadoPedido.confirmado,
    'en_camino' => EstadoPedido.enCamino,
    'listo_recojo' => EstadoPedido.listoRecojo,
    'entregado' => EstadoPedido.entregado,
    'cancelado' => EstadoPedido.cancelado,
    _ => null,
  };
  if (numero is! num || saldo is! num || estado == null) return null;
  return ComprobantePorRevisar(
    comprobante: ComprobantePago.fromJson(fila),
    numeroPedido: numero.toInt(),
    estadoPedido: estado,
    saldoPendienteCentimos: saldo.toInt(),
  );
}

/// Parámetros de `crear_pedido` para un pedido que el distribuidor toma a
/// nombre de un cliente.
Map<String, dynamic> parametrosCrearPedido(
  String distribuidorId,
  NuevoPedido pedido,
) {
  return {
    'p_distribuidor_id': distribuidorId,
    'p_items': [
      for (final linea in pedido.lineas)
        {'presentacion_id': linea.presentacionId, 'cantidad': linea.cantidad},
    ],
    'p_clave_idempotencia': pedido.claveIdempotencia,
    'p_despacho': switch (pedido.despacho) {
      DespachoPedido.reparto => 'reparto',
      DespachoPedido.recojo => 'recojo',
    },
    'p_condicion_pago': _condicion(pedido.condicionPago),
    'p_cliente_id': pedido.clienteId,
    'p_metodo_pago': switch (pedido.metodoPago) {
      null => null,
      final metodo => _metodo(metodo),
    },
    'p_nota': _oNulo(pedido.nota),
    // Sin dirección elegida no viaja: la base usa la del negocio.
    'p_direccion_entrega_id': ?pedido.direccionEntregaId,
  };
}

String _metodo(MetodoPago metodo) => switch (metodo) {
  MetodoPago.efectivo => 'efectivo',
  MetodoPago.billeteraDigital => 'billetera_digital',
  MetodoPago.transferencia => 'transferencia',
};

String _condicion(CondicionPago condicion) => switch (condicion) {
  CondicionPago.contado => 'contado',
  CondicionPago.credito => 'credito',
};

String? _oNulo(String? texto) {
  final limpio = texto?.trim() ?? '';
  return limpio.isEmpty ? null : limpio;
}
