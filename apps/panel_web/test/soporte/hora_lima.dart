import 'package:panel_web/src/shared/zona_horaria.dart';

/// El momento en que en el distribuidor (Lima) son esa fecha y hora. Las
/// pruebas lo usan en vez de `DateTime(...)` para no depender de la zona
/// horaria de la máquina que las corre.
DateTime enLima(
  int anio, [
  int mes = 1,
  int dia = 1,
  int hora = 0,
  int minuto = 0,
]) => instanteDistribuidor(anio, mes, dia, hora, minuto);
