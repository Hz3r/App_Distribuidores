import 'package:core/core.dart';

import '../catalogo/montar_cliente.dart';
import '../registro/dobles.dart';

/// El perfil de la persona de las pruebas ("p1", como las membresías).
Perfil perfilDePrueba({String nombre = 'José Ramírez'}) => Perfil(
  id: 'p1',
  nombre: nombre,
  esSuperAdmin: false,
  creadoEn: DateTime.utc(2026),
);

/// La bodega de las pruebas de pantalla con los datos de contacto que se
/// pidan; el distribuidor es "Licores del Norte".
Membresia bodegaConDatos({
  String? telefono = '+51 987 654 321',
  String? direccion,
  String? referencia,
  String? documento,
  String? telefonoDistribuidor,
}) {
  final base = bodegaDePrueba();
  return base.copyWith(
    clienteNegocio: ClienteNegocio(
      id: base.clienteNegocioId!,
      distribuidorId: base.distribuidorId,
      nombreNegocio: base.clienteNegocio!.nombreNegocio,
      documento: documento,
      direccion: direccion,
      referencia: referencia,
      telefono: telefono,
      activo: true,
      creadoEn: DateTime.utc(2026),
      creditoHabilitado: false,
    ),
    distribuidor: base.distribuidor!.copyWith(telefono: telefonoDistribuidor),
  );
}

/// Un repartidor de "Licores del Norte" (d1).
Membresia repartidorDePrueba() {
  final base = membresia('d1', rol: RolMembresia.repartidor);
  return base.copyWith(
    distribuidor: base.distribuidor!.copyWith(
      configTema: const ConfigTema(nombre: 'Licores del Norte'),
    ),
  );
}
