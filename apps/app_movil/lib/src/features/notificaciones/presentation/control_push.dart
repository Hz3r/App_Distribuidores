import 'dart:async';
import 'dart:developer' as developer;

import 'package:core/core.dart' show supabase;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../config/firebase_env.dart';
import '../../sesion/presentation/sesion_activa.dart';
import '../data/dispositivos_repositorio_supabase.dart';
import '../data/push_servicio_firebase.dart';
import '../domain/push.dart';
import 'notificaciones_providers.dart';

part 'control_push.g.dart';

/// El servicio de push del teléfono; las pruebas lo reemplazan con un doble.
/// Sin la configuración de Firebase en el entorno (o fuera de Android e iOS)
/// es uno inactivo: la app funciona igual, sin push.
@Riverpod(keepAlive: true)
PushServicio pushServicio(Ref ref) {
  final opciones = FirebaseEnv.opcionesPara(defaultTargetPlatform);
  if (kIsWeb || opciones == null) return const PushServicioInactivo();
  return PushServicioFirebase(
    opciones: opciones,
    plataforma: defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
  );
}

/// Repositorio inyectable; las pruebas lo reemplazan con un doble.
@Riverpod(keepAlive: true)
DispositivosRepositorio dispositivosRepositorio(Ref ref) =>
    DispositivosRepositorioSupabase(supabase);

/// Conecta el push del teléfono con la cuenta: mientras hay una membresía
/// activa, pide permiso, registra el dispositivo (y lo vuelve a registrar si
/// Firebase cambia el token), refresca la campana cuando llega un aviso con
/// la app abierta y publica en [state] cada aviso que la persona toca, para
/// que la app navegue.
///
/// Nada de esto es crítico: cualquier fallo se registra y la app sigue. Se
/// reinicia al cambiar de persona.
@Riverpod(keepAlive: true)
class ControlPush extends _$ControlPush {
  /// El token registrado a nombre de la persona; `null` si no hay.
  String? _token;
  final _escuchas = <StreamSubscription<void>>[];

  /// Cuenta los reinicios: lo que queda de uno anterior no vale.
  int _generacion = 0;

  @override
  AperturaPush? build() {
    final perfilId = ref.watch(
      membresiaActivaProvider.select((m) => m?.perfilId),
    );
    final generacion = ++_generacion;
    _cancelarEscuchas();
    ref.onDispose(_cancelarEscuchas);
    if (perfilId != null) unawaited(_activar(generacion));
    return null;
  }

  void _cancelarEscuchas() {
    for (final escucha in _escuchas) {
      unawaited(escucha.cancel());
    }
    _escuchas.clear();
  }

  bool _vigente(int generacion) => ref.mounted && generacion == _generacion;

  Future<void> _activar(int generacion) async {
    try {
      final servicio = ref.read(pushServicioProvider);
      if (!await servicio.iniciar() || !_vigente(generacion)) return;
      _escuchas
        ..add(
          servicio.tokensNuevos.listen(
            (token) => unawaited(_registrar(servicio, token, generacion)),
            onError: _registrarFallo,
          ),
        )
        ..add(
          servicio.aperturas.listen((apertura) {
            if (_vigente(generacion)) state = apertura;
          }, onError: _registrarFallo),
        )
        ..add(
          servicio.enPrimerPlano.listen((_) {
            if (_vigente(generacion)) ref.invalidate(notificacionesProvider);
          }, onError: _registrarFallo),
        );
      final token = await servicio.token();
      if (token != null) await _registrar(servicio, token, generacion);
    } catch (e, st) {
      _registrarFallo(e, st);
    }
  }

  Future<void> _registrar(
    PushServicio servicio,
    String token,
    int generacion,
  ) async {
    if (!_vigente(generacion)) return;
    try {
      await ref
          .read(dispositivosRepositorioProvider)
          .registrar(token: token, plataforma: servicio.plataforma);
      if (_vigente(generacion)) _token = token;
    } catch (e, st) {
      _registrarFallo(e, st);
    }
  }

  void _registrarFallo(Object error, [StackTrace? pila]) {
    developer.log(
      'Las notificaciones push no están disponibles.',
      name: 'push',
      error: error,
      stackTrace: pila,
    );
  }

  /// Antes de cerrar sesión: quita el dispositivo de la cuenta y pide a
  /// Firebase olvidar el token, para que el teléfono no siga recibiendo los
  /// avisos de quien sale. Si falla, no impide cerrar sesión.
  Future<void> desvincular() async {
    final token = _token;
    if (token == null) return;
    _token = null;
    try {
      await ref.read(dispositivosRepositorioProvider).quitar(token);
    } catch (e, st) {
      _registrarFallo(e, st);
    }
    try {
      await ref.read(pushServicioProvider).olvidarToken();
    } catch (e, st) {
      _registrarFallo(e, st);
    }
  }
}
