import '../../../shared/formato.dart';
import '../../../shared/zona_horaria.dart';

/// Periodos de un toque de la pantalla Reportes.
enum PeriodoRapido { esteMes, mesPasado, ultimos7Dias, ultimos30Dias }

/// Rango de días de calendario **del distribuidor** de un reporte: desde
/// el día [desde] hasta el día anterior a [hasta]. Los dos son días (en
/// UTC solo como campos); para consultar la BD se usan [desdeInstante] y
/// [hastaInstante].
class Periodo {
  const Periodo({required this.desde, required this.hasta, this.rapido});

  final DateTime desde;

  /// Exclusivo: el día siguiente al último día del periodo.
  final DateTime hasta;

  /// De qué atajo salió, o null si la persona eligió las fechas.
  final PeriodoRapido? rapido;

  /// Último día incluido en el periodo.
  DateTime get ultimoDia =>
      DateTime.utc(hasta.year, hasta.month, hasta.day - 1);

  /// Momento real en que empieza el periodo en el distribuidor.
  DateTime get desdeInstante =>
      instanteDistribuidor(desde.year, desde.month, desde.day);

  /// Momento real en que termina (exclusivo) en el distribuidor.
  DateTime get hastaInstante =>
      instanteDistribuidor(hasta.year, hasta.month, hasta.day);

  /// `1 nov 2026 al 25 nov 2026`, o un solo día si empieza y termina igual.
  String get descripcion => desde == ultimoDia
      ? fechaDeCalendario(desde)
      : '${fechaDeCalendario(desde)} al ${fechaDeCalendario(ultimoDia)}';

  /// Para el nombre del archivo exportado: `2026-11-01_a_2026-11-25`.
  String get paraArchivo => '${_iso(desde)}_a_${_iso(ultimoDia)}';

  @override
  bool operator ==(Object other) =>
      other is Periodo &&
      other.desde == desde &&
      other.hasta == hasta &&
      other.rapido == rapido;

  @override
  int get hashCode => Object.hash(desde, hasta, rapido);
}

String _iso(DateTime dia) =>
    '${dia.year}-${'${dia.month}'.padLeft(2, '0')}-'
    '${'${dia.day}'.padLeft(2, '0')}';

/// El rango de un atajo en el momento [ahora], con el "hoy" del
/// distribuidor. Los que llegan "hasta hoy" incluyen el día de hoy completo.
Periodo periodoRapido(PeriodoRapido rapido, DateTime ahora) {
  final hoy = diaDistribuidor(ahora);
  // Con `DateTime.utc(año, mes, día ± n)`: días de calendario.
  final manana = DateTime.utc(hoy.year, hoy.month, hoy.day + 1);
  return switch (rapido) {
    PeriodoRapido.esteMes => Periodo(
      desde: DateTime.utc(hoy.year, hoy.month),
      hasta: manana,
      rapido: rapido,
    ),
    PeriodoRapido.mesPasado => Periodo(
      desde: DateTime.utc(hoy.year, hoy.month - 1),
      hasta: DateTime.utc(hoy.year, hoy.month),
      rapido: rapido,
    ),
    PeriodoRapido.ultimos7Dias => Periodo(
      desde: DateTime.utc(hoy.year, hoy.month, hoy.day - 6),
      hasta: manana,
      rapido: rapido,
    ),
    PeriodoRapido.ultimos30Dias => Periodo(
      desde: DateTime.utc(hoy.year, hoy.month, hoy.day - 29),
      hasta: manana,
      rapido: rapido,
    ),
  };
}

/// Periodo elegido a mano en el calendario: del día [primero] al día
/// [ultimo], ambos incluidos. Solo importan sus campos de fecha.
Periodo periodoEntre(DateTime primero, DateTime ultimo) => Periodo(
  desde: DateTime.utc(primero.year, primero.month, primero.day),
  hasta: DateTime.utc(ultimo.year, ultimo.month, ultimo.day + 1),
);
