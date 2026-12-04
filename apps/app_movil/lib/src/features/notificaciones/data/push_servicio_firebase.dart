import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import '../domain/push.dart';

/// [PushServicio] con Firebase Cloud Messaging. Firebase se inicia desde Dart
/// con [_opciones] (ver `FirebaseEnv`), sin `google-services.json` ni
/// `GoogleService-Info.plist` en el repositorio.
///
/// Usa el token de registro de FCM (`getToken`, `onTokenRefresh`,
/// `deleteToken`): es el destino `message.token` con el que envía la Edge
/// Function `enviar-push`. El paquete los marca como obsoletos a favor de
/// `register()`, que entrega un Installation ID; cambiar a ese destino exige
/// cambiar también el envío en la función, así que van juntos cuando toque.
class PushServicioFirebase implements PushServicio {
  PushServicioFirebase({required this._opciones, required this.plataforma});

  final FirebaseOptions _opciones;

  @override
  final String plataforma;

  FirebaseMessaging get _mensajeria => FirebaseMessaging.instance;

  @override
  Future<bool> iniciar() async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: _opciones);
    }
    final permiso = await _mensajeria.requestPermission();
    return permiso.authorizationStatus == AuthorizationStatus.authorized ||
        permiso.authorizationStatus == AuthorizationStatus.provisional;
  }

  @override
  // ignore: deprecated_member_use
  Future<String?> token() => _mensajeria.getToken();

  @override
  // ignore: deprecated_member_use
  Stream<String> get tokensNuevos => _mensajeria.onTokenRefresh;

  @override
  Stream<AperturaPush> get aperturas async* {
    // El aviso que abrió la app estando cerrada.
    final inicial = await _mensajeria.getInitialMessage();
    if (inicial != null) yield aperturaDe(inicial.data);
    yield* FirebaseMessaging.onMessageOpenedApp.map((m) => aperturaDe(m.data));
  }

  @override
  Stream<void> get enPrimerPlano => FirebaseMessaging.onMessage.map((_) {});

  @override
  // ignore: deprecated_member_use
  Future<void> olvidarToken() => _mensajeria.deleteToken();
}

/// [PushServicio] de un teléfono sin push: no hace nada. Es el que se usa si
/// el entorno no trae la configuración de Firebase o la plataforma no es
/// Android ni iOS.
class PushServicioInactivo implements PushServicio {
  const PushServicioInactivo();

  @override
  String get plataforma => 'android';

  @override
  Future<bool> iniciar() async => false;

  @override
  Future<String?> token() async => null;

  @override
  Stream<String> get tokensNuevos => const Stream.empty();

  @override
  Stream<AperturaPush> get aperturas => const Stream.empty();

  @override
  Stream<void> get enPrimerPlano => const Stream.empty();

  @override
  Future<void> olvidarToken() async {}
}
