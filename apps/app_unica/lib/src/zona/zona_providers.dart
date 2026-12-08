import 'package:app_movil/modulo.dart';
import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'zona.dart';

part 'zona_providers.g.dart';

/// Repositorio de membresías de la app del cliente que además recuerda la
/// última lectura completa: su control de acceso solo conserva las de
/// cliente y repartidor, y aquí hacen falta también las del panel. Así se
/// decide con la misma lectura, sin pedirla dos veces.
class MembresiasLeidas implements MembresiasRepositorio {
  MembresiasLeidas(this._repositorio);

  final MembresiasRepositorio _repositorio;

  /// Todas las membresías de la última lectura.
  List<Membresia> todas = const [];

  @override
  Future<List<Membresia>> listarMias() async =>
      todas = await _repositorio.listarMias();

  @override
  String? distribuidorPreferido() => _repositorio.distribuidorPreferido();

  @override
  Future<void> guardarDistribuidorPreferido(String distribuidorId) =>
      _repositorio.guardarDistribuidorPreferido(distribuidorId);
}

/// Las pruebas lo reemplazan con uno sobre un repositorio doble.
@Riverpod(keepAlive: true)
MembresiasLeidas membresiasLeidas(Ref ref) =>
    MembresiasLeidas(MembresiasRepositorioSupabase(supabase));

/// Hace que la app del cliente lea sus membresías con [MembresiasLeidas]. Va
/// en el `ProviderScope` raíz.
final Override usarMembresiasLeidas = membresiasRepositorioProvider
    .overrideWith((ref) => ref.watch(membresiasLeidasProvider));

/// Quita este teléfono de los avisos de la bodega.
@Riverpod(keepAlive: true)
Future<void> Function() quitarPush(Ref ref) =>
    () => ref.read(controlPushProvider.notifier).desvincular();

/// Lo que eligió una persona que tiene las dos zonas; `null` si aún no elige.
/// Se olvida al cerrar sesión: vale para esta entrada, no para la siguiente.
@Riverpod(keepAlive: true)
class ZonaElegida extends _$ZonaElegida {
  @override
  Zona? build() {
    ref.watch(controlAccesoProvider.select((acceso) => acceso is SinSesion));
    return null;
  }

  void comprar() => state = Zona.cliente;

  /// Entra al panel. La app del cliente ya registró el teléfono para los
  /// avisos de la bodega; desde el panel no habría cómo quitarlo al cerrar
  /// sesión, así que se quita ahora.
  void administrar() {
    state = Zona.panel;
    ref.read(quitarPushProvider)().ignore();
  }
}

/// Zona que se muestra ahora. Mientras la app del cliente no termina de
/// cargar el acceso (que incluye canjear un código de invitación), es la
/// suya: ahí están el ingreso, la espera y el reintento.
@Riverpod(keepAlive: true)
Zona zonaActual(Ref ref) {
  if (ref.watch(controlAccesoProvider) is! ConAcceso) return Zona.cliente;
  final zona = zonaPara(ref.watch(membresiasLeidasProvider).todas);
  if (zona != Zona.elegir) return zona;
  return ref.watch(zonaElegidaProvider) ?? Zona.elegir;
}
