import 'package:core/core.dart';

/// Membresía de prueba de la persona `p1` en [distribuidorId].
Membresia membresia(
  RolMembresia rol, {
  String distribuidorId = 'd1',
  EstadoMembresia estado = EstadoMembresia.activa,
  bool conDistribuidor = true,
}) => Membresia(
  id: 'm-$distribuidorId-${rol.name}',
  perfilId: 'p1',
  distribuidorId: distribuidorId,
  rol: rol,
  estado: estado,
  creadoEn: DateTime.utc(2026),
  distribuidor: conDistribuidor
      ? Distribuidor(
          id: distribuidorId,
          nombre: 'Distribuidor $distribuidorId',
          slug: distribuidorId,
          estado: EstadoDistribuidor.activo,
          moneda: 'PEN',
          zonaHoraria: 'America/Lima',
          configTema: const ConfigTema(),
          creadoEn: DateTime.utc(2026),
        )
      : null,
);
