import 'dart:developer' as developer;

import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../shared/lectura_vigente.dart';
import '../../sesion/presentation/sesion_activa.dart';
import '../data/notificaciones_repositorio_supabase.dart';
import '../domain/notificaciones_repositorio.dart';

part 'notificaciones_providers.g.dart';

/// Repositorio inyectable; las pruebas lo reemplazan con un doble.
@Riverpod(keepAlive: true)
NotificacionesRepositorio notificacionesRepositorio(Ref ref) =>
    NotificacionesRepositorioSupabase(supabase);

/// Las notificaciones de una persona, con la identidad para la que se
/// leyeron.
typedef NotificacionesDeLaPersona = ({
  String distribuidorId,
  String perfilId,
  List<Notificacion> notificaciones,
});

/// Las notificaciones más recientes de la persona en el distribuidor activo.
/// Mientras alguien las mira, se vuelven a leer cuando llega una nueva
/// (Realtime). También al cambiar de distribuidor o de cuenta y al
/// invalidarlo. Sin membresía activa falla con [StateError]. Sin reintentos
/// automáticos.
@Riverpod(retry: sinReintentos)
Future<NotificacionesDeLaPersona> notificaciones(Ref ref) async {
  final (:distribuidorId, :perfilId) = ref.watch(
    membresiaActivaProvider.select(
      (m) => (distribuidorId: m?.distribuidorId, perfilId: m?.perfilId),
    ),
  );
  if (distribuidorId == null || perfilId == null) {
    throw StateError('No hay una membresía activa para leer notificaciones.');
  }
  final repositorio = ref.watch(notificacionesRepositorioProvider);
  final escucha = repositorio
      .nuevas(perfilId: perfilId)
      .listen(
        (_) => ref.invalidateSelf(),
        onError: (Object error) => developer.log(
          'No se pudo escuchar las notificaciones nuevas.',
          name: 'notificaciones',
          error: error,
        ),
      );
  ref.onDispose(escucha.cancel);
  final lista = await repositorio.recientes(distribuidorId: distribuidorId);
  return (
    distribuidorId: distribuidorId,
    perfilId: perfilId,
    notificaciones: lista,
  );
}

/// Las notificaciones como las lee una pantalla: la [lectura] de
/// [notificacionesProvider] y la lista, solo si es de la persona y el
/// distribuidor activos. Mientras llega la de otra, es `null`.
({
  AsyncValue<NotificacionesDeLaPersona> lectura,
  List<Notificacion>? notificaciones,
})
observarNotificaciones(WidgetRef ref) {
  final (:distribuidorId, :perfilId) = ref.watch(
    membresiaActivaProvider.select(
      (m) => (distribuidorId: m?.distribuidorId, perfilId: m?.perfilId),
    ),
  );
  final lectura = ref.watch(notificacionesProvider);
  return (
    lectura: lectura,
    notificaciones: lectura
        .valorVigente(
          (n) => n.distribuidorId == distribuidorId && n.perfilId == perfilId,
        )
        ?.notificaciones,
  );
}

/// Marca como leídas las notificaciones [ids] (todas si es `null`) y vuelve
/// a leerlas. Un fallo no se muestra: seguirán sin leer hasta el próximo
/// intento.
Future<void> marcarNotificacionesLeidas(
  WidgetRef ref, {
  List<String>? ids,
}) async {
  final distribuidorId = ref.read(membresiaActivaProvider)?.distribuidorId;
  if (distribuidorId == null) return;
  final contenedor = ProviderScope.containerOf(ref.context, listen: false);
  try {
    await ref
        .read(notificacionesRepositorioProvider)
        .marcarLeidas(distribuidorId: distribuidorId, ids: ids);
  } catch (e, st) {
    developer.log(
      'No se pudieron marcar las notificaciones como leídas.',
      name: 'notificaciones',
      error: e,
      stackTrace: st,
    );
    return;
  }
  contenedor.invalidate(notificacionesProvider);
}
