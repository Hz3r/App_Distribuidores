import 'package:core/core.dart';

/// Algo que pasó con los pedidos del distribuidor mientras el panel está
/// abierto (Supabase Realtime sobre las tablas `pedidos` y
/// `comprobantes_pago`, contrato módulo 3 y migración 11).
sealed class EventoEnVivo {
  const EventoEnVivo();
}

/// Entró un pedido nuevo.
final class PedidoNuevo extends EventoEnVivo {
  const PedidoNuevo({
    required this.id,
    required this.numero,
    required this.clienteId,
    this.creadoPor,
    this.totalCentimos,
    this.despacho,
  });

  final String id;
  final int numero;
  final String clienteId;

  /// Para el aviso: cuánto suma y si se reparte o lo recogen.
  final int? totalCentimos;
  final DespachoPedido? despacho;

  /// Quién lo registró: la bodega desde la app, o alguien del panel.
  final String? creadoPor;

  @override
  bool operator ==(Object other) => other is PedidoNuevo && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Un pedido cambió (estado, cobro, cancelación).
final class PedidoCambiado extends EventoEnVivo {
  const PedidoCambiado(this.id);

  final String id;
}

/// La bodega envió un comprobante de pago, o alguien lo revisó.
final class ComprobanteCambiado extends EventoEnVivo {
  const ComprobanteCambiado(this.pedidoId);

  final String pedidoId;
}

/// La conexión en vivo se abrió o se cortó.
final class ConexionEnVivo extends EventoEnVivo {
  const ConexionEnVivo({required this.conectada});

  final bool conectada;
}

/// Escucha los cambios de los pedidos de un distribuidor. La base de datos
/// aplica los mismos permisos que a las lecturas.
abstract interface class AvisosPedidos {
  /// Al cancelar la suscripción al flujo, se deja de escuchar.
  Stream<EventoEnVivo> escuchar(String distribuidorId);
}

/// Estado de la conexión en vivo, para mostrarlo en pantalla.
enum ConexionPedidos {
  /// Sin distribuidor activo: no se escucha.
  inactiva,
  conectando,
  conectada,

  /// Se cortó: la lista solo se actualiza con el botón.
  desconectada,
}

/// Lo que el panel sabe de los pedidos en vivo.
class EstadoEnVivo {
  const EstadoEnVivo({required this.conexion, this.ultimoNuevo});

  static const inactivo = EstadoEnVivo(conexion: ConexionPedidos.inactiva);

  final ConexionPedidos conexion;

  /// El último pedido que llegó de otra persona (para avisarlo una vez).
  final PedidoNuevo? ultimoNuevo;

  EstadoEnVivo copyWith({
    ConexionPedidos? conexion,
    PedidoNuevo? ultimoNuevo,
  }) => EstadoEnVivo(
    conexion: conexion ?? this.conexion,
    ultimoNuevo: ultimoNuevo ?? this.ultimoNuevo,
  );
}

/// Convierte la fila de `pedidos` que manda Realtime en un evento. Null si
/// la fila no trae lo mínimo (no debería pasar).
PedidoNuevo? pedidoNuevoDesde(Map<String, dynamic> fila) {
  final id = fila['id'];
  final numero = fila['numero'];
  final clienteId = fila['cliente_id'];
  if (id is! String || numero is! num || clienteId is! String) return null;
  final creadoPor = fila['creado_por'];
  final total = fila['total_centimos'];
  return PedidoNuevo(
    id: id,
    numero: numero.toInt(),
    clienteId: clienteId,
    creadoPor: creadoPor is String ? creadoPor : null,
    totalCentimos: total is num ? total.toInt() : null,
    despacho: switch (fila['despacho']) {
      'reparto' => DespachoPedido.reparto,
      'recojo' => DespachoPedido.recojo,
      _ => null,
    },
  );
}

/// Título de la pestaña del navegador: con los pedidos por confirmar
/// delante, para verlos desde otra pestaña.
String tituloConPendientes(String base, int porConfirmar) =>
    porConfirmar > 0 ? '($porConfirmar) $base' : base;
