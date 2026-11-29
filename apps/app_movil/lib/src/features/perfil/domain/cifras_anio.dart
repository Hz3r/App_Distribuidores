import '../../inicio/domain/resumen_compras.dart' show desfaseZonaDistribuidor;

/// El instante (UTC) en que empezó el año de [ahora] en la zona del
/// distribuidor: el 1 de enero a las 00:00 de esa zona. Las cifras del perfil
/// cuentan los pedidos desde aquí.
DateTime inicioDeAnio(
  DateTime ahora, {
  Duration desfaseZona = desfaseZonaDistribuidor,
}) {
  final local = ahora.toUtc().add(desfaseZona);
  return DateTime.utc(local.year).subtract(desfaseZona);
}

/// El año de [ahora] en la zona del distribuidor: el de las cifras del
/// perfil ("Pedidos en 2026").
int anioEnZona(
  DateTime ahora, {
  Duration desfaseZona = desfaseZonaDistribuidor,
}) => ahora.toUtc().add(desfaseZona).year;
