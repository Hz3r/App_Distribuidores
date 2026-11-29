/// Hora del distribuidor, no la de la computadora: "hoy", "este mes" y lo
/// vencido se cuentan donde está el negocio.
///
/// Igual que `app_movil` (contrato, sección 7): por ahora todos los
/// distribuidores están en Perú, así que se usa **America/Lima, UTC−5 fijo**
/// (sin horario de verano) para cualquier `zona_horaria`. Cuando haya uno
/// fuera de Perú, las dos apps deben pasar juntas a la zona exacta.
///
/// Hay dos clases de fecha:
/// - **momentos** (`timestamptz`: creación de un pedido, un pago): se
///   convierten con [horaDistribuidor];
/// - **fechas de calendario** (`date`: `vence_en`, periodos del plan): la
///   BD ya las calculó en la zona del distribuidor; se usan tal cual con
///   [diaCalendario], sin convertir, o se correrían un día.
library;

/// Desfase de la zona del distribuidor respecto de UTC.
const desfaseDistribuidor = Duration(hours: -5);

/// La hora "de pared" del distribuidor en el momento [instante]: un
/// `DateTime` en UTC cuyos campos (año, mes, día, hora) son los del
/// distribuidor. Es UTC solo para que nada lo vuelva a convertir; no es un
/// momento real y no debe compararse con uno.
DateTime horaDistribuidor(DateTime instante) =>
    instante.toUtc().add(desfaseDistribuidor);

/// El día de calendario del distribuidor en el momento [instante], a las
/// 00:00 (en UTC, solo como campos).
DateTime diaDistribuidor(DateTime instante) {
  final pared = horaDistribuidor(instante);
  return DateTime.utc(pared.year, pared.month, pared.day);
}

/// El momento real (UTC) en que empieza ese día y hora en el distribuidor.
/// Acepta valores fuera de rango como `DateTime` (mes 0 = diciembre del año
/// anterior, día 32 = el 1 del mes siguiente).
DateTime instanteDistribuidor(
  int anio, [
  int mes = 1,
  int dia = 1,
  int hora = 0,
  int minuto = 0,
]) => DateTime.utc(anio, mes, dia, hora, minuto).subtract(desfaseDistribuidor);

/// Una fecha de calendario (`date` de la BD) como día, sin convertir zona.
DateTime diaCalendario(DateTime fecha) =>
    DateTime.utc(fecha.year, fecha.month, fecha.day);
