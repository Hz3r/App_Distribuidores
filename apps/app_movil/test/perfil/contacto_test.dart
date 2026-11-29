import 'package:app_movil/src/features/perfil/domain/contacto.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('iniciales', () {
    test('dos palabras: la primera letra de cada una', () {
      expect(iniciales('Bodega Don Pepe'), 'BD');
    });

    test('una palabra: sus dos primeras letras', () {
      expect(iniciales('Pepe'), 'PE');
      expect(iniciales('X'), 'X');
    });

    test('vacío o solo espacios: "?"', () {
      expect(iniciales(''), '?');
      expect(iniciales('   '), '?');
    });

    test('ignora los espacios de más', () {
      expect(iniciales('  Don    Pepe  '), 'DP');
    });

    test('pasa a mayúsculas', () {
      expect(iniciales('bodega don pepe'), 'BD');
      expect(iniciales('pepe'), 'PE');
    });
  });

  group('teléfonos', () {
    const peruanos = ['+51 987 654 321', '987654321', '51987654321'];

    test('un celular peruano da el mismo enlace en cualquier formato', () {
      for (final t in peruanos) {
        expect(enlaceWhatsapp(t).toString(), 'https://wa.me/51987654321');
        expect(enlaceLlamada(t).toString(), 'tel:+51987654321');
      }
    });

    test('un fijo con prefijo: se puede llamar pero no hay WhatsApp', () {
      expect(enlaceWhatsapp('(01) 555-1234'), isNull);
      expect(enlaceLlamada('(01) 555-1234').toString(), 'tel:015551234');
    });

    test('un número extranjero con + conserva el +', () {
      expect(enlaceLlamada('+1 415 555 0100').toString(), 'tel:+14155550100');
      expect(enlaceWhatsapp('+1 415 555 0100'), isNull);
    });

    test('menos de 6 dígitos no se puede llamar', () {
      expect(enlaceLlamada('12345'), isNull);
      expect(enlaceLlamada('123456').toString(), 'tel:123456');
    });

    test('sin dígitos o sin teléfono: ambos nulos', () {
      for (final t in ['abc', '', null]) {
        expect(enlaceWhatsapp(t), isNull);
        expect(enlaceLlamada(t), isNull);
      }
    });
  });
}
