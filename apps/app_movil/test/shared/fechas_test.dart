import 'package:app_movil/src/shared/fechas.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // 26 nov 2026, 10:00 en Lima (15:00 UTC).
  final ahora = DateTime.utc(2026, 11, 26, 15);

  test('hoy: "Hoy, 10:24 a.m."', () {
    expect(
      fechaCorta(DateTime.utc(2026, 11, 26, 15, 24), ahora: ahora),
      'Hoy, 10:24 a.m.',
    );
  });

  test('otro día del mismo año: "18 nov · 9:10 a.m."', () {
    expect(
      fechaCorta(DateTime.utc(2026, 11, 18, 14, 10), ahora: ahora),
      '18 nov · 9:10 a.m.',
    );
  });

  test('otro año: "18 nov 2025 · 9:10 a.m."', () {
    expect(
      fechaCorta(DateTime.utc(2025, 11, 18, 14, 10), ahora: ahora),
      '18 nov 2025 · 9:10 a.m.',
    );
  });

  test('las 12 de la tarde son "12:05 p.m." y la medianoche "12:30 a.m."', () {
    expect(
      fechaCorta(DateTime.utc(2026, 11, 26, 17, 5), ahora: ahora),
      'Hoy, 12:05 p.m.',
    );
    expect(
      fechaCorta(DateTime.utc(2026, 11, 26, 5, 30), ahora: ahora),
      'Hoy, 12:30 a.m.',
    );
  });

  test('por la tarde usa 12 horas con "p.m."', () {
    expect(
      fechaCorta(DateTime.utc(2026, 11, 26, 23, 45), ahora: ahora),
      'Hoy, 6:45 p.m.',
    );
  });

  test('03:30Z es el día anterior en Lima: no dice "Hoy"', () {
    // 26 nov 03:30Z = 25 nov 10:30 p.m. en Lima.
    expect(
      fechaCorta(DateTime.utc(2026, 11, 26, 3, 30), ahora: ahora),
      '25 nov · 10:30 p.m.',
    );
  });

  test('"Hoy" compara días en la zona del distribuidor, no en UTC', () {
    // Ahora: 27 nov 02:00Z = 26 nov 9:00 p.m. en Lima.
    final tarde = DateTime.utc(2026, 11, 27, 2);
    expect(
      fechaCorta(DateTime.utc(2026, 11, 26, 20), ahora: tarde),
      'Hoy, 3:00 p.m.',
    );
  });

  test('el año se compara en la zona del distribuidor', () {
    // 1 ene 2027 03:00Z = 31 dic 2026 10:00 p.m. en Lima.
    expect(
      fechaCorta(
        DateTime.utc(2027, 1, 1, 3),
        ahora: DateTime.utc(2027, 1, 5, 15),
      ),
      '31 dic 2026 · 10:00 p.m.',
    );
  });

  test('usa los meses abreviados en español, con "set" para septiembre', () {
    const esperados = [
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
    for (var mes = 1; mes <= 12; mes++) {
      expect(
        fechaCorta(DateTime.utc(2026, mes, 3, 17), ahora: ahora),
        '3 ${esperados[mes - 1]} · 12:00 p.m.',
        reason: 'mes $mes',
      );
    }
  });

  test('acepta otro desfase de zona', () {
    expect(
      fechaCorta(
        DateTime.utc(2026, 11, 26, 15, 24),
        ahora: ahora,
        desfaseZona: const Duration(hours: 1),
      ),
      'Hoy, 4:24 p.m.',
    );
  });

  group('fechaDia', () {
    test('un día de este año: "5 dic"', () {
      expect(fechaDia(DateTime(2026, 12, 5), ahora: ahora), '5 dic');
    });

    test('de otro año lleva el año', () {
      expect(fechaDia(DateTime(2027, 1, 3), ahora: ahora), '3 ene 2027');
    });

    test('no mueve el día por la zona: es una fecha de calendario', () {
      expect(fechaDia(DateTime.utc(2026, 12, 5), ahora: ahora), '5 dic');
    });
  });
}
