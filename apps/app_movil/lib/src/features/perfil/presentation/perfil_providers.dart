import 'dart:developer' as developer;

import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../shared/elegir_imagen.dart';
import '../../../shared/lectura_vigente.dart';
import '../../inicio/presentation/inicio_providers.dart';
import '../../sesion/presentation/sesion_activa.dart';
import '../data/perfil_repositorio_supabase.dart';
import '../domain/cifras_anio.dart';
import '../domain/perfil_repositorio.dart';

part 'perfil_providers.g.dart';

/// Repositorio inyectable; las pruebas lo reemplazan con un doble.
///
/// Es el único lugar de `presentation` del perfil que construye la
/// implementación de `data`.
@Riverpod(keepAlive: true)
PerfilRepositorio perfilRepositorio(Ref ref) =>
    PerfilRepositorioSupabase(supabase);

/// Abre un enlace (`tel:` o WhatsApp) fuera de la app; `false` si no se
/// pudo. Las pruebas lo reemplazan para no lanzar nada.
@Riverpod(keepAlive: true)
Future<bool> Function(Uri) abrirEnlace(Ref ref) =>
    (enlace) => launchUrl(enlace, mode: LaunchMode.externalApplication);

/// Las cifras del año de una bodega, con la identidad para la que se leyeron.
typedef CifrasDelAnio = ({
  String distribuidorId,
  String clienteId,
  int pedidos,
  int compradoCentimos,
});

/// Pedidos no cancelados y lo comprado en el año en curso (en la zona del
/// distribuidor) por la bodega activa. Se vuelve a leer al cambiar de
/// distribuidor o de bodega y al invalidarlo ([invalidarTrasPedido]). Sin una
/// membresía de bodega activa falla con [StateError]. Sin reintentos
/// automáticos.
@Riverpod(retry: sinReintentos)
Future<CifrasDelAnio> cifrasAnio(Ref ref) async {
  final (:distribuidorId, :clienteId) = ref.watch(
    membresiaActivaProvider.select(
      (m) =>
          (distribuidorId: m?.distribuidorId, clienteId: m?.clienteNegocioId),
    ),
  );
  if (distribuidorId == null || clienteId == null) {
    throw StateError('No hay una bodega activa para leer sus cifras.');
  }
  final desde = inicioDeAnio(ref.read(relojProvider)());
  final cifras = await ref
      .watch(perfilRepositorioProvider)
      .cifrasDesde(
        distribuidorId: distribuidorId,
        clienteId: clienteId,
        desde: desde,
      );
  return (
    distribuidorId: distribuidorId,
    clienteId: clienteId,
    pedidos: cifras.pedidos,
    compradoCentimos: cifras.compradoCentimos,
  );
}

/// Las cifras como las lee la pantalla: la [lectura] de [cifrasAnioProvider]
/// y las [cifras], solo si son de la bodega activa. Mientras llegan las de
/// otra, [cifras] es `null`.
({AsyncValue<CifrasDelAnio> lectura, CifrasDelAnio? cifras}) observarCifras(
  WidgetRef ref,
) {
  final (:distribuidorId, :clienteId) = ref.watch(
    membresiaActivaProvider.select(
      (m) =>
          (distribuidorId: m?.distribuidorId, clienteId: m?.clienteNegocioId),
    ),
  );
  final lectura = ref.watch(cifrasAnioProvider);
  return (
    lectura: lectura,
    cifras: lectura.valorVigente(
      (c) => c.distribuidorId == distribuidorId && c.clienteId == clienteId,
    ),
  );
}

/// El perfil de la persona con sesión (su nombre). Se vuelve a leer al
/// cambiar de cuenta; `ref.invalidate(miPerfilProvider)` lo refresca. Sin
/// reintentos automáticos.
@Riverpod(retry: sinReintentos)
Future<Perfil?> miPerfil(Ref ref) async {
  ref.watch(membresiaActivaProvider.select((m) => m?.perfilId));
  return ref.watch(perfilRepositorioProvider).miPerfil();
}

/// El perfil como lo lee la pantalla: la [lectura] de [miPerfilProvider] y el
/// [perfil], solo si es de la persona de la membresía activa.
({AsyncValue<Perfil?> lectura, Perfil? perfil}) observarPerfil(WidgetRef ref) {
  final perfilId = ref.watch(
    membresiaActivaProvider.select((m) => m?.perfilId),
  );
  final lectura = ref.watch(miPerfilProvider);
  return (
    lectura: lectura,
    perfil: lectura.valorVigente((p) => p != null && p.id == perfilId),
  );
}

/// Avisos de [FotoPerfil].
const avisoFotoGuardada = 'Foto actualizada';
const avisoFotoQuitada = 'Foto quitada';
const avisoFotoFallida = 'No se pudo cambiar la foto. Inténtalo de nuevo.';

/// Cambia o quita la foto de perfil de la persona. [state] es `true`
/// mientras hay un cambio en curso; otro se ignora.
@Riverpod(keepAlive: true)
class FotoPerfil extends _$FotoPerfil {
  @override
  bool build() {
    ref.watch(membresiaActivaProvider.select((m) => m?.perfilId));
    return false;
  }

  /// Abre la cámara o la galería ([origen]), sube la foto y la deja como
  /// foto de perfil en lugar de [rutaActual]. Devuelve el aviso para la
  /// persona; `null` si canceló o ya había un cambio en curso.
  Future<String?> cambiar(OrigenImagen origen, {String? rutaActual}) async {
    if (state) return null;
    state = true;
    try {
      final imagen = await ref.read(elegirImagenProvider)(origen);
      if (imagen == null) return null;
      await ref
          .read(perfilRepositorioProvider)
          .cambiarFoto(
            bytes: imagen.bytes,
            extension: imagen.extension,
            tipoMime: imagen.tipoMime,
            rutaAnterior: rutaActual,
          );
      ref.invalidate(miPerfilProvider);
      return avisoFotoGuardada;
    } catch (e, st) {
      developer.log(
        'No se pudo cambiar la foto de perfil.',
        name: 'perfil',
        error: e,
        stackTrace: st,
      );
      return avisoFotoFallida;
    } finally {
      if (ref.mounted) state = false;
    }
  }

  /// Deja a la persona sin foto. Devuelve el aviso; `null` si ya había un
  /// cambio en curso.
  Future<String?> quitar({String? rutaActual}) async {
    if (state) return null;
    state = true;
    try {
      await ref
          .read(perfilRepositorioProvider)
          .quitarFoto(rutaAnterior: rutaActual);
      ref.invalidate(miPerfilProvider);
      return avisoFotoQuitada;
    } catch (e, st) {
      developer.log(
        'No se pudo quitar la foto de perfil.',
        name: 'perfil',
        error: e,
        stackTrace: st,
      );
      return avisoFotoFallida;
    } finally {
      if (ref.mounted) state = false;
    }
  }
}
