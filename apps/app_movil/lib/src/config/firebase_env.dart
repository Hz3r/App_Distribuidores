import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Configuración de Firebase para las notificaciones push, inyectada en
/// compilación con `--dart-define-from-file=env/dev.json`, igual que la de
/// Supabase. Son los valores públicos de la app en Firebase (los mismos de
/// `google-services.json` y `GoogleService-Info.plist`), no una clave de
/// servidor.
///
/// Si falta alguno, la app funciona igual pero sin push.
abstract final class FirebaseEnv {
  static const String projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const String senderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
  );
  static const String androidApiKey = String.fromEnvironment(
    'FIREBASE_ANDROID_API_KEY',
  );
  static const String androidAppId = String.fromEnvironment(
    'FIREBASE_ANDROID_APP_ID',
  );
  static const String iosApiKey = String.fromEnvironment(
    'FIREBASE_IOS_API_KEY',
  );
  static const String iosAppId = String.fromEnvironment('FIREBASE_IOS_APP_ID');
  static const String iosBundleId = String.fromEnvironment(
    'FIREBASE_IOS_BUNDLE_ID',
  );

  /// Las opciones de Firebase para [plataforma]; `null` si no es Android ni
  /// iOS o si el entorno no trae sus valores.
  static FirebaseOptions? opcionesPara(TargetPlatform plataforma) =>
      switch (plataforma) {
        TargetPlatform.android => opcionesFirebase(
          apiKey: androidApiKey,
          appId: androidAppId,
          projectId: projectId,
          senderId: senderId,
        ),
        TargetPlatform.iOS => opcionesFirebase(
          apiKey: iosApiKey,
          appId: iosAppId,
          projectId: projectId,
          senderId: senderId,
          iosBundleId: iosBundleId,
        ),
        _ => null,
      };
}

/// Arma las [FirebaseOptions]; `null` si falta la clave, el id de la app, el
/// proyecto o el remitente.
@visibleForTesting
FirebaseOptions? opcionesFirebase({
  required String apiKey,
  required String appId,
  required String projectId,
  required String senderId,
  String iosBundleId = '',
}) {
  if ([apiKey, appId, projectId, senderId].any((v) => v.trim().isEmpty)) {
    return null;
  }
  return FirebaseOptions(
    apiKey: apiKey,
    appId: appId,
    projectId: projectId,
    messagingSenderId: senderId,
    iosBundleId: iosBundleId.trim().isEmpty ? null : iosBundleId,
  );
}
