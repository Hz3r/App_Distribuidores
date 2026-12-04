import 'dart:developer' as developer;

import 'package:core/core.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../shared/widgets/ajustar_imagen_dialogo.dart';
import '../../sesion/presentation/control_acceso.dart';
import '../data/configuracion_repositorio_supabase.dart';
import '../data/selector_imagen_navegador.dart';
import '../domain/configuracion_repositorio.dart';
import '../domain/plan_vigente.dart';
import '../domain/validaciones.dart';

part 'configuracion_providers.g.dart';

// Único lugar de `presentation` que construye las implementaciones de
// `data`; las pruebas reemplazan estos providers con dobles.

@Riverpod(keepAlive: true)
ConfiguracionRepositorio configuracionRepositorio(Ref ref) =>
    ConfiguracionRepositorioSupabase(supabase);

@Riverpod(keepAlive: true)
SelectorImagen selectorImagen(Ref ref) => const SelectorImagenNavegador();

/// Paso de encuadre antes de subir una imagen (logo, foto de producto).
@Riverpod(keepAlive: true)
AjustadorImagen ajustadorImagen(Ref ref) => const AjustadorConDialogo();

/// Plan del distribuidor activo, o null si no tiene suscripción.
@riverpod
Future<PlanVigente?> planVigente(Ref ref) async {
  final membresia = ref.watch(membresiaActivaProvider);
  if (membresia == null) return null;
  final todas = await ref
      .watch(configuracionRepositorioProvider)
      .listarSuscripciones(membresia.distribuidorId);
  return elegirPlan(todas);
}

/// Escrituras de la configuración. Tras guardar, actualizan el distribuidor
/// en el acceso para que el menú lo muestre al instante. Lanzan
/// [ErrorConfiguracion]; la pantalla lo convierte en mensaje con
/// [mensajeDeConfiguracion].
///
/// `keepAlive`: las pantallas lo leen sin escucharlo y sus métodos siguen
/// usando el `ref` después de esperar a la red.
@Riverpod(keepAlive: true)
AccionesConfiguracion accionesConfiguracion(Ref ref) =>
    AccionesConfiguracion(ref);

class AccionesConfiguracion {
  AccionesConfiguracion(this._ref);

  final Ref _ref;

  ConfiguracionRepositorio get _repositorio =>
      _ref.read(configuracionRepositorioProvider);

  Distribuidor get _distribuidor {
    final distribuidor = _ref.read(membresiaActivaProvider)?.distribuidor;
    if (distribuidor == null) {
      throw const ErrorConfiguracion(MotivoErrorConfiguracion.sinPermiso);
    }
    return distribuidor;
  }

  Future<void> guardarNegocio(DatosNegocio datos) async {
    final actualizado = await _repositorio.actualizarNegocio(
      _distribuidor.id,
      datos,
    );
    _ref
        .read(controlAccesoProvider.notifier)
        .actualizarDistribuidor(actualizado);
  }

  /// Guarda nombre comercial, colores y logo. Con [app], la app de los
  /// clientes lleva esa otra marca (modo individual); sin ella, la misma del
  /// panel.
  ///
  /// Si se suben logos y luego algo falla, borra lo subido. Si todo sale
  /// bien, borra los logos que ya no usa ni el panel ni la app (solo los que
  /// subió el panel).
  Future<void> guardarMarca({
    required String nombreComercial,
    required String colorPrimario,
    required String colorSecundario,
    required CambioImagen logo,
    DatosMarcaApp? app,
  }) async {
    final distribuidor = _distribuidor;
    final anterior = distribuidor.configTema;
    // Antes de subir nada: un archivo que no sirve no llega a Storage.
    for (final cambio in [logo, ?app?.logo]) {
      if (cambio case NuevaImagen(:final bytes)
          when tipoDeImagen(bytes) == null || validarLogo(bytes) != null) {
        throw const ErrorConfiguracion(MotivoErrorConfiguracion.datoInvalido);
      }
    }

    final subidos = <String>[];
    Future<String?> resolver(CambioImagen cambio, String? actual) async {
      switch (cambio) {
        case MantenerImagen():
          return actual;
        case QuitarImagen():
          return null;
        case NuevaImagen(:final bytes):
          final url = await _repositorio.subirLogo(
            distribuidor.id,
            bytes,
            tipoDeImagen(bytes)!,
          );
          subidos.add(url);
          return url;
      }
    }

    final Distribuidor actualizado;
    try {
      final logoUrl = await resolver(logo, anterior.logoUrl);
      final marcaApp = app == null
          ? null
          : MarcaApp(
              logoUrl: await resolver(app.logo, anterior.marcaDeLaApp.logoUrl),
              colorPrimario: app.colorPrimario,
              colorSecundario: app.colorSecundario,
            );
      actualizado = await _repositorio.guardarTema(
        distribuidor.id,
        ConfigTema(
          nombre: nombreComercial.trim(),
          logoUrl: logoUrl,
          colorPrimario: colorPrimario,
          colorSecundario: colorSecundario,
          app: marcaApp,
        ),
      );
    } catch (_) {
      for (final url in subidos) {
        await _borrarSinFallar(url, distribuidor.id);
      }
      rethrow;
    }

    _ref
        .read(controlAccesoProvider.notifier)
        .actualizarDistribuidor(actualizado);
    final enUso = _logosDe(actualizado.configTema);
    for (final url in _logosDe(anterior).difference(enUso)) {
      await _borrarSinFallar(url, distribuidor.id);
    }
  }

  /// Logos que usa una marca: el del panel y el de la app.
  Set<String> _logosDe(ConfigTema tema) => {?tema.logoUrl, ?tema.app?.logoUrl};

  /// Borra un logo que ya no se usa. Si falla, solo queda un archivo
  /// huérfano en el bucket: se registra y no se molesta a la persona.
  Future<void> _borrarSinFallar(String url, String distribuidorId) async {
    final ruta = rutaDeLogo(url, distribuidorId);
    if (ruta == null) return;
    try {
      await _repositorio.borrarArchivo(ruta);
    } catch (e, st) {
      developer.log(
        'No se pudo borrar el logo anterior.',
        name: 'configuracion',
        error: e,
        stackTrace: st,
      );
    }
  }
}

/// Mensaje para la persona según por qué falló la operación.
String mensajeDeConfiguracion(Object error) {
  final motivo = error is ErrorConfiguracion
      ? error.motivo
      : MotivoErrorConfiguracion.desconocido;
  return switch (motivo) {
    MotivoErrorConfiguracion.sinPermiso =>
      'Solo el administrador puede cambiar la configuración.',
    MotivoErrorConfiguracion.datoInvalido =>
      'Hay un dato o un archivo que no es válido. Revísalo e inténtalo de '
          'nuevo.',
    MotivoErrorConfiguracion.desconocido =>
      'No pudimos guardar. Revisa tu conexión e inténtalo de nuevo.',
  };
}
