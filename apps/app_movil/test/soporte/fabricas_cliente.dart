import 'package:core/core.dart';

/// Una dirección de entrega adicional de la bodega de las pruebas
/// ("cn-d1" en "d1").
DireccionEntrega direccionDePrueba(
  String id, {
  String etiqueta = 'Almacén',
  String direccion = 'Jr. Unión 456, Comas',
  String? referencia,
}) => DireccionEntrega(
  id: id,
  distribuidorId: 'd1',
  clienteNegocioId: 'cn-d1',
  etiqueta: etiqueta,
  direccion: direccion,
  referencia: referencia,
  creadoEn: DateTime.utc(2026, 12),
);

/// Una notificación de la persona de las pruebas ("p1" en "d1").
Notificacion notificacionDePrueba(
  String id, {
  String titulo = 'Pedido #7 confirmado',
  String cuerpo = 'Tu distribuidor confirmó tu pedido.',
  String? pedidoId = 'ped-7',
  bool leida = false,
  DateTime? creadoEn,
}) => Notificacion(
  id: id,
  distribuidorId: 'd1',
  perfilId: 'p1',
  pedidoId: pedidoId,
  titulo: titulo,
  cuerpo: cuerpo,
  leidaEn: leida ? DateTime.utc(2026, 11, 26, 14) : null,
  creadoEn: creadoEn ?? DateTime.utc(2026, 11, 26, 13),
);

/// Una persona de la bodega de las pruebas.
UsuarioNegocio usuarioDePrueba(
  String perfilId, {
  required String nombre,
  String? telefono,
  EstadoMembresia estado = EstadoMembresia.activa,
  DateTime? desde,
}) => UsuarioNegocio(
  perfilId: perfilId,
  nombre: nombre,
  telefono: telefono,
  estado: estado,
  desde: desde ?? DateTime.utc(2026, 11, 20, 15),
);
