import '../features/inicio/domain/resumen_compras.dart'
    show desfaseZonaDistribuidor;

/// Fecha y hora cortas de [instante] en la zona del distribuidor
/// ([desfaseZona], por defecto America/Lima):
/// "Hoy, 10:24 a.m.", "18 nov · 9:10 a.m." o, de otro año,
/// "18 nov 2025 · 9:10 a.m.". "Hoy" y el año se comparan con [ahora] en esa
/// misma zona.
String fechaCorta(
  DateTime instante, {
  required DateTime ahora,
  Duration desfaseZona = desfaseZonaDistribuidor,
}) {
  final local = instante.toUtc().add(desfaseZona);
  final hoy = ahora.toUtc().add(desfaseZona);
  final hora = _hora12(local);
  if (local.year == hoy.year &&
      local.month == hoy.month &&
      local.day == hoy.day) {
    return 'Hoy, $hora';
  }
  final dia = '${local.day} ${_meses[local.month - 1]}';
  final fecha = local.year == hoy.year ? dia : '$dia ${local.year}';
  return '$fecha · $hora';
}

/// Un día de calendario (como `vence_en`, que es una `date`): "5 dic" o, de
/// otro año que [ahora], "5 dic 2027". No cambia de zona: se usan el día, el
/// mes y el año tal cual.
String fechaDia(DateTime fecha, {required DateTime ahora}) {
  final dia = '${fecha.day} ${_meses[fecha.month - 1]}';
  final actual = ahora.toUtc().add(desfaseZonaDistribuidor).year;
  return fecha.year == actual ? dia : '$dia ${fecha.year}';
}

/// "10:24 a.m.", "12:05 p.m.", "12:30 a.m.".
String _hora12(DateTime local) {
  final h = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minutos = local.minute.toString().padLeft(2, '0');
  return '$h:$minutos ${local.hour < 12 ? 'a.m.' : 'p.m.'}';
}

const _meses = [
  'ene',
  'feb',
  'mar',
  'abr',
  'may',
  'jun',
  'jul',
  'ago',
  'set',
  'oct',
  'nov',
  'dic',
];
