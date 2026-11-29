import 'package:app_movil/src/features/perfil/domain/cifras_anio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('inicioDeAnio', () {
    test('el 1 de enero 00:00 de Lima es las 05:00 UTC', () {
      expect(
        inicioDeAnio(DateTime.utc(2026, 11, 29, 15)),
        DateTime.utc(2026, 1, 1, 5),
      );
    });

    test('a las 03:00 UTC del 1 de enero aún es 31 de diciembre en Lima', () {
      expect(
        inicioDeAnio(DateTime.utc(2027, 1, 1, 3)),
        DateTime.utc(2026, 1, 1, 5),
      );
    });

    test('a las 05:00 UTC del 1 de enero ya empezó el año nuevo', () {
      expect(
        inicioDeAnio(DateTime.utc(2027, 1, 1, 5)),
        DateTime.utc(2027, 1, 1, 5),
      );
    });

    test('respeta otro desfase de zona', () {
      expect(
        inicioDeAnio(
          DateTime.utc(2026, 6, 1),
          desfaseZona: const Duration(hours: 2),
        ),
        DateTime.utc(2025, 12, 31, 22),
      );
    });
  });

  group('anioEnZona', () {
    test('es el año de la zona del distribuidor, no el de UTC', () {
      expect(anioEnZona(DateTime.utc(2027, 1, 1, 3)), 2026);
      expect(anioEnZona(DateTime.utc(2027, 1, 1, 5)), 2027);
    });
  });
}
