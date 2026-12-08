import 'package:app_unica/src/zona/zona.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

import '../soporte/membresias.dart';

void main() {
  group('zona según las membresías de la cuenta', () {
    for (final rol in [RolMembresia.admin, RolMembresia.vendedor]) {
      test('${rol.name}: al panel del distribuidor', () {
        expect(zonaPara([membresia(rol)]), Zona.panel);
      });
    }

    for (final rol in [RolMembresia.cliente, RolMembresia.repartidor]) {
      test('${rol.name}: a la app del cliente', () {
        expect(zonaPara([membresia(rol)]), Zona.cliente);
      });
    }

    test('con las dos cosas, la persona elige', () {
      expect(
        zonaPara([
          membresia(RolMembresia.admin),
          membresia(RolMembresia.cliente, distribuidorId: 'd2'),
        ]),
        Zona.elegir,
      );
    });

    test('sin membresías: a la app del cliente, que explica qué hacer', () {
      expect(zonaPara([]), Zona.cliente);
    });

    test('una membresía suspendida o de un distribuidor que no se puede ver '
        'no cuenta', () {
      expect(
        zonaPara([
          membresia(RolMembresia.admin, estado: EstadoMembresia.suspendida),
          membresia(
            RolMembresia.vendedor,
            distribuidorId: 'd2',
            conDistribuidor: false,
          ),
        ]),
        Zona.cliente,
      );
      expect(
        zonaPara([
          membresia(RolMembresia.admin),
          membresia(
            RolMembresia.cliente,
            distribuidorId: 'd2',
            estado: EstadoMembresia.suspendida,
          ),
        ]),
        Zona.panel,
      );
    });
  });
}
