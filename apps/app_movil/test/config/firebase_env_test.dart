import 'package:app_movil/src/config/firebase_env.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('con todos los valores arma las opciones de Firebase', () {
    final opciones = opcionesFirebase(
      apiKey: 'clave',
      appId: '1:123:android:abc',
      projectId: 'proyecto',
      senderId: '123',
    );

    expect(opciones?.apiKey, 'clave');
    expect(opciones?.appId, '1:123:android:abc');
    expect(opciones?.projectId, 'proyecto');
    expect(opciones?.messagingSenderId, '123');
    expect(opciones?.iosBundleId, isNull);
  });

  test('el bundle de iOS viaja solo si existe', () {
    expect(
      opcionesFirebase(
        apiKey: 'clave',
        appId: '1:123:ios:abc',
        projectId: 'proyecto',
        senderId: '123',
        iosBundleId: 'pe.demo.app',
      )?.iosBundleId,
      'pe.demo.app',
    );
  });

  test('si falta cualquiera de los cuatro, no hay push', () {
    for (final faltante in ['apiKey', 'appId', 'projectId', 'senderId']) {
      expect(
        opcionesFirebase(
          apiKey: faltante == 'apiKey' ? ' ' : 'clave',
          appId: faltante == 'appId' ? '' : 'app',
          projectId: faltante == 'projectId' ? '' : 'proyecto',
          senderId: faltante == 'senderId' ? '' : '123',
        ),
        isNull,
        reason: faltante,
      );
    }
  });

  test('sin configuración en el entorno (como en las pruebas y en CI), '
      'ninguna plataforma tiene push', () {
    for (final plataforma in TargetPlatform.values) {
      expect(
        FirebaseEnv.opcionesPara(plataforma),
        isNull,
        reason: '$plataforma',
      );
    }
  });
}
