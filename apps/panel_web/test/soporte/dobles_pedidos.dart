import 'package:core/core.dart';
import 'package:panel_web/src/features/pedidos/domain/comprobantes.dart';
import 'package:panel_web/src/features/pedidos/domain/flujo_pedido.dart';
import 'package:panel_web/src/features/pedidos/domain/pedidos_repositorio.dart';

import 'dobles_clientes.dart';

/// Pedido de prueba del distribuidor `d1`, con una línea si no se pasan
/// [items]. Por defecto: recibido, reparto, contado y sin cobrar.
Pedido pedido(
  String id, {
  int numero = 1,
  String clienteId = 'c1',
  EstadoPedido estado = EstadoPedido.recibido,
  DespachoPedido despacho = DespachoPedido.reparto,
  CondicionPago condicion = CondicionPago.contado,
  int total = 10000,
  int? saldo,
  DateTime? venceEn,
  String? nota,
  String? motivoCancelacion,
  DateTime? creadoEn,
  List<PedidoItem>? items,
}) {
  final pendiente = saldo ?? total;
  return Pedido(
    id: id,
    distribuidorId: 'd1',
    numero: numero,
    clienteId: clienteId,
    estado: estado,
    despacho: despacho,
    direccionEntrega: 'Av. Los Olivos 123',
    notaCliente: nota,
    totalCentimos: total,
    condicionPago: condicion,
    estadoPago: pendiente == 0
        ? EstadoPago.pagado
        : pendiente == total
        ? EstadoPago.pendiente
        : EstadoPago.parcial,
    saldoPendienteCentimos: pendiente,
    plazoCreditoDias: condicion == CondicionPago.credito ? 15 : null,
    venceEn: venceEn,
    motivoCancelacion: motivoCancelacion,
    claveIdempotencia: 'clave-$id',
    creadoEn: creadoEn ?? ahoraDePrueba.subtract(const Duration(hours: 2)),
    items:
        items ??
        [
          PedidoItem(
            id: 'i-$id',
            distribuidorId: 'd1',
            pedidoId: id,
            presentacionId: 'pr1',
            productoId: 'p1',
            nombreProducto: 'Cerveza Lager',
            nombrePresentacion: 'Caja x12',
            factor: 12,
            cantidad: 2,
            precioUnitarioCentimos: total ~/ 2,
            subtotalCentimos: total,
            creadoEn: ahoraDePrueba,
          ),
        ],
    eventos: [
      PedidoEvento(
        id: 'e-$id',
        distribuidorId: 'd1',
        pedidoId: id,
        estadoNuevo: EstadoPedido.recibido,
        creadoEn: ahoraDePrueba.subtract(const Duration(hours: 2)),
      ),
    ],
  );
}

Pago pago(
  String id, {
  required String pedidoId,
  int monto = 4000,
  MetodoPago metodo = MetodoPago.efectivo,
  bool anulado = false,
}) {
  return Pago(
    id: id,
    distribuidorId: 'd1',
    pedidoId: pedidoId,
    clienteId: 'c1',
    montoCentimos: monto,
    metodo: metodo,
    anuladoEn: anulado ? ahoraDePrueba : null,
    creadoEn: ahoraDePrueba.subtract(const Duration(hours: 1)),
  );
}

/// Comprobante de prueba: por defecto, S/ 60.00 por Yape o Plin, en
/// revisión, enviado hace media hora.
ComprobantePago comprobante(
  String id, {
  required String pedidoId,
  String clienteId = 'c1',
  int monto = 6000,
  MetodoPago metodo = MetodoPago.billeteraDigital,
  String? operacion,
  EstadoComprobante estado = EstadoComprobante.pendiente,
  String? motivoRechazo,
  DateTime? creadoEn,
}) {
  return ComprobantePago(
    id: id,
    distribuidorId: 'd1',
    pedidoId: pedidoId,
    clienteId: clienteId,
    montoCentimos: monto,
    metodo: metodo,
    numeroOperacion: operacion,
    imagenRuta: 'd1/$clienteId/$id.jpg',
    estado: estado,
    motivoRechazo: motivoRechazo,
    creadoEn: creadoEn ?? ahoraDePrueba.subtract(const Duration(minutes: 30)),
  );
}

/// Doble de [PedidosRepositorio]: devuelve listas fijas y anota cada
/// escritura en [llamadas], en orden. [fallarEn] hace fallar la operación
/// con ese nombre. Un cambio de estado se refleja en [pedidos], y revisar
/// un comprobante, en [comprobantes].
class PedidosDoble implements PedidosRepositorio {
  PedidosDoble({
    List<Pedido>? pedidos,
    Map<String, List<Pago>>? pagos,
    List<ComprobantePago>? comprobantes,
  }) : pedidos = pedidos ?? [],
       pagos = pagos ?? {},
       comprobantes = comprobantes ?? [];

  List<Pedido> pedidos;
  Map<String, List<Pago>> pagos;
  List<ComprobantePago> comprobantes;
  final llamadas = <String>[];
  String? fallarEn;
  MotivoErrorPedidos motivo = MotivoErrorPedidos.desconocido;
  int lecturas = 0;

  void _anotar(String operacion, String detalle) {
    if (fallarEn == operacion) throw ErrorPedidos(motivo);
    llamadas.add('$operacion $detalle');
  }

  /// Cada página pedida: `grupo desde+cantidad busqueda`.
  final paginas = <String>[];

  @override
  Future<Map<GrupoPedidos, int>> contarPorGrupo(String distribuidorId) async {
    if (fallarEn == 'contarPorGrupo') throw ErrorPedidos(motivo);
    return {
      for (final grupo in GrupoPedidos.values)
        grupo: pedidos.where((p) => grupoDe(p.estado) == grupo).length,
    };
  }

  /// Devuelve [pedidos] en el orden en que están (los dobles se arman del
  /// más nuevo al más antiguo), filtrados por etapa y búsqueda.
  @override
  Future<PaginaPedidos> listarPagina(
    String distribuidorId, {
    required GrupoPedidos grupo,
    required int desde,
    required int cantidad,
    BusquedaPedidos? busqueda,
  }) async {
    lecturas++;
    paginas.add(
      '${grupo.name} $desde+$cantidad '
      '${busqueda == null ? '-' : 'n=${busqueda.numero} c=${busqueda.clienteIds.join(',')}'}',
    );
    if (fallarEn == 'listarPagina') throw ErrorPedidos(motivo);
    final coinciden = [
      for (final p in pedidos)
        if (grupoDe(p.estado) == grupo &&
            (busqueda == null ||
                p.numero == busqueda.numero ||
                busqueda.clienteIds.contains(p.clienteId)))
          p,
    ];
    final tanda = coinciden.skip(desde).take(cantidad).toList();
    return PaginaPedidos(tanda, hayMas: coinciden.length > desde + cantidad);
  }

  @override
  Future<Pedido?> leerPedido(String pedidoId) async {
    if (fallarEn == 'leerPedido') throw ErrorPedidos(motivo);
    return pedidos.where((p) => p.id == pedidoId).firstOrNull;
  }

  /// Fecha con la que se pidió el último resumen.
  DateTime? ultimoDesde;

  @override
  Future<List<Pedido>> listarPedidosDesde(
    String distribuidorId,
    DateTime desde,
  ) async {
    ultimoDesde = desde;
    if (fallarEn == 'listarPedidosDesde') throw ErrorPedidos(motivo);
    return [
      for (final p in pedidos)
        if (!p.creadoEn.isBefore(desde)) p,
    ];
  }

  /// Rango con el que se pidió el último reporte.
  (DateTime, DateTime)? ultimoRango;

  @override
  Future<List<Pedido>> listarPedidosEntre(
    String distribuidorId,
    DateTime desde,
    DateTime hasta,
  ) async {
    ultimoRango = (desde, hasta);
    if (fallarEn == 'listarPedidosEntre') throw ErrorPedidos(motivo);
    return [
      for (final p in pedidos.reversed)
        if (!p.creadoEn.isBefore(desde) && p.creadoEn.isBefore(hasta)) p,
    ];
  }

  @override
  Future<List<Pago>> listarPagos(String pedidoId) async =>
      pagos[pedidoId] ?? const [];

  @override
  Future<List<Pedido>> listarConSaldo(String distribuidorId) async {
    if (fallarEn == 'listarConSaldo') throw ErrorPedidos(motivo);
    return [
      for (final p in pedidos)
        if (p.estado != EstadoPedido.cancelado && p.saldoPendienteCentimos > 0)
          p,
    ];
  }

  @override
  Future<List<Pedido>> listarPedidosDeCliente(String clienteId) async {
    if (fallarEn == 'listarPedidosDeCliente') throw ErrorPedidos(motivo);
    return [
      for (final p in pedidos)
        if (p.clienteId == clienteId) p,
    ];
  }

  @override
  Future<List<Pago>> listarPagosDeCliente(
    String clienteId, {
    int limite = 100,
  }) async {
    if (fallarEn == 'listarPagosDeCliente') throw ErrorPedidos(motivo);
    final suyos = [
      for (final lista in pagos.values)
        for (final pago in lista)
          if (pago.clienteId == clienteId) pago,
    ]..sort((a, b) => b.creadoEn.compareTo(a.creadoEn));
    return suyos.take(limite).toList();
  }

  @override
  Future<String> crearPedido(String distribuidorId, NuevoPedido nuevo) async {
    _anotar(
      'crearPedido',
      '$distribuidorId cliente=${nuevo.clienteId} '
          '${nuevo.lineas.map((l) => '${l.presentacionId}x${l.cantidad}').join(',')} '
          '${nuevo.despacho.name} ${nuevo.condicionPago.name} '
          'metodo=${nuevo.metodoPago?.name} '
          'nota=${nuevo.nota}'
          '${nuevo.direccionEntregaId == null ? '' : ' direccion=${nuevo.direccionEntregaId}'}',
    );
    pedidos = [
      pedido(
        'nuevo',
        numero: 99,
        clienteId: nuevo.clienteId,
        despacho: nuevo.despacho,
      ),
      ...pedidos,
    ];
    return 'nuevo';
  }

  @override
  Future<void> cambiarEstado(
    String pedidoId,
    EstadoPedido estado, {
    String? nota,
  }) async {
    _anotar('cambiarEstado', '$pedidoId ${estado.name} nota=$nota');
    pedidos = [
      for (final p in pedidos)
        if (p.id == pedidoId)
          p.copyWith(estado: estado, motivoCancelacion: nota)
        else
          p,
    ];
  }

  @override
  Future<void> registrarPago({
    required String pedidoId,
    required int montoCentimos,
    required MetodoPago metodo,
    String? referencia,
  }) async {
    _anotar(
      'registrarPago',
      '$pedidoId $montoCentimos ${metodo.name} ref=$referencia',
    );
  }

  @override
  Future<void> anularPago(String pagoId, String motivo) async {
    _anotar('anularPago', '$pagoId $motivo');
  }

  @override
  Future<List<ComprobantePorRevisar>> listarComprobantesPendientes(
    String distribuidorId,
  ) async {
    if (fallarEn == 'listarComprobantesPendientes') throw ErrorPedidos(motivo);
    final porRevisar = <ComprobantePorRevisar>[];
    for (final c in comprobantes) {
      final suPedido = pedidos.where((p) => p.id == c.pedidoId).firstOrNull;
      if (c.estado != EstadoComprobante.pendiente || suPedido == null) continue;
      porRevisar.add(
        ComprobantePorRevisar(
          comprobante: c,
          numeroPedido: suPedido.numero,
          estadoPedido: suPedido.estado,
          saldoPendienteCentimos: suPedido.saldoPendienteCentimos,
        ),
      );
    }
    return porRevisar..sort(
      (a, b) => a.comprobante.creadoEn.compareTo(b.comprobante.creadoEn),
    );
  }

  @override
  Future<List<ComprobantePago>> listarComprobantes(String pedidoId) async {
    if (fallarEn == 'listarComprobantes') throw ErrorPedidos(motivo);
    return [
      for (final c in comprobantes)
        if (c.pedidoId == pedidoId) c,
    ];
  }

  /// Rutas de las fotos que se pidieron ver.
  final fotosPedidas = <String>[];

  @override
  Future<String> urlComprobante(String imagenRuta) async {
    fotosPedidas.add(imagenRuta);
    if (fallarEn == 'urlComprobante') throw ErrorPedidos(motivo);
    return 'https://fotos.prueba/$imagenRuta?token=x';
  }

  @override
  Future<void> aprobarComprobante(
    String comprobanteId, {
    int? montoCentimos,
  }) async {
    _anotar('aprobarComprobante', '$comprobanteId monto=$montoCentimos');
    final aprobado = comprobantes.firstWhere((c) => c.id == comprobanteId);
    final cobrado = montoCentimos ?? aprobado.montoCentimos;
    comprobantes = [
      for (final c in comprobantes)
        if (c.id == comprobanteId)
          c.copyWith(
            estado: EstadoComprobante.aprobado,
            pagoId: 'pg-$comprobanteId',
          )
        else
          c,
    ];
    pedidos = [
      for (final p in pedidos)
        if (p.id == aprobado.pedidoId)
          p.copyWith(
            saldoPendienteCentimos: p.saldoPendienteCentimos - cobrado,
            estadoPago: p.saldoPendienteCentimos == cobrado
                ? EstadoPago.pagado
                : EstadoPago.parcial,
          )
        else
          p,
    ];
    pagos[aprobado.pedidoId] = [
      ...?pagos[aprobado.pedidoId],
      pago(
        'pg-$comprobanteId',
        pedidoId: aprobado.pedidoId,
        monto: cobrado,
        metodo: aprobado.metodo,
      ),
    ];
  }

  @override
  Future<void> rechazarComprobante(String comprobanteId, String motivo) async {
    _anotar('rechazarComprobante', '$comprobanteId $motivo');
    comprobantes = [
      for (final c in comprobantes)
        if (c.id == comprobanteId)
          c.copyWith(estado: EstadoComprobante.rechazado, motivoRechazo: motivo)
        else
          c,
    ];
  }
}
