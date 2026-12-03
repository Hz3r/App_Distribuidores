import 'dart:developer' as developer;

import 'package:core/core.dart' show supabase;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../shared/elegir_imagen.dart';
import '../../../shared/lectura_vigente.dart';
import '../../sesion/presentation/sesion_activa.dart';
import '../data/comprobantes_repositorio_supabase.dart';
import '../data/credito_repositorio_supabase.dart';
import '../domain/carrito.dart';
import '../domain/comprobantes_repositorio.dart';
import '../domain/credito_repositorio.dart';
import '../domain/opciones_pedido.dart';

part 'carrito_providers.g.dart';

/// Carrito de la sesión, solo en memoria. Se vacía cuando cambia la
/// membresía activa: otro distribuidor, otra persona o cierre de sesión.
///
/// Mientras [carritoBloqueadoProvider] es `true` (hay un envío sin
/// confirmar), no se puede cambiar.
@Riverpod(keepAlive: true)
class CarritoActual extends _$CarritoActual {
  @override
  Carrito build() {
    // Releer la misma membresía (mismo id) no vacía el carrito.
    ref.watch(membresiaActivaProvider.select((m) => m?.id));
    return const Carrito.vacio();
  }

  bool get _bloqueado => ref.read(carritoBloqueadoProvider);

  /// Suma [cantidad] a la presentación. Devuelve `false` si no hizo nada
  /// porque el carrito está bloqueado.
  bool agregar(String presentacionId, int cantidad, {required int disponible}) {
    if (_bloqueado) return false;
    state = state.agregar(presentacionId, cantidad, disponible: disponible);
    return true;
  }

  /// Fija la cantidad de la presentación. Devuelve `false` si no hizo nada
  /// porque el carrito está bloqueado.
  bool fijar(String presentacionId, int cantidad, {required int disponible}) {
    if (_bloqueado) return false;
    state = state.fijar(presentacionId, cantidad, disponible: disponible);
    return true;
  }

  /// Fija el carrito entero (por ejemplo, el resultado de repetir un
  /// pedido).
  void reemplazar(Carrito carrito) {
    if (_bloqueado) return;
    state = carrito;
  }

  void quitar(String presentacionId) {
    if (_bloqueado) return;
    state = state.quitar(presentacionId);
  }

  void vaciar() {
    if (_bloqueado) return;
    state = state.vaciar();
  }
}

/// Entrega, pago y nota del pedido en curso. Tiene el mismo ciclo de vida
/// que el carrito: vuelve a los valores por defecto al cambiar la membresía
/// activa. No cambia mientras [carritoBloqueadoProvider] es `true`.
@Riverpod(keepAlive: true)
class OpcionesPedidoActuales extends _$OpcionesPedidoActuales {
  @override
  OpcionesPedido build() {
    ref.watch(membresiaActivaProvider.select((m) => m?.id));
    return const OpcionesPedido();
  }

  void fijar(OpcionesPedido opciones) {
    if (ref.read(carritoBloqueadoProvider)) return;
    state = opciones;
  }
}

/// El carrito no se puede editar: un envío quedó sin confirmar y no se sabe
/// si el pedido se creó. Vuelve a `false` al cambiar la membresía activa.
@Riverpod(keepAlive: true)
class CarritoBloqueado extends _$CarritoBloqueado {
  @override
  bool build() {
    ref.watch(membresiaActivaProvider.select((m) => m?.id));
    return false;
  }

  void fijar(bool bloqueado) => state = bloqueado;
}

/// Repositorio inyectable; las pruebas lo reemplazan con un doble.
@Riverpod(keepAlive: true)
CreditoRepositorio creditoRepositorio(Ref ref) =>
    CreditoRepositorioSupabase(supabase);

/// Lo que la bodega [clienteId] debe a crédito a [distribuidorId], en
/// céntimos. Sin reintentos automáticos: un fallo se ve de inmediato.
@Riverpod(retry: sinReintentos)
Future<int> deudaCredito(Ref ref, String distribuidorId, String clienteId) =>
    ref
        .watch(creditoRepositorioProvider)
        .deuda(distribuidorId: distribuidorId, clienteId: clienteId);

/// Repositorio inyectable; las pruebas lo reemplazan con un doble.
@Riverpod(keepAlive: true)
ComprobantesRepositorio comprobantesRepositorio(Ref ref) =>
    ComprobantesRepositorioSupabase(supabase);

/// Aviso cuando el comprobante no se pudo subir.
const avisoComprobanteFallido =
    'No se pudo subir el comprobante. Inténtalo de nuevo.';

/// Adjunta el comprobante de pago al pedido en curso: abre la cámara o la
/// galería, sube la imagen y deja su ruta en las opciones del pedido.
/// [state] es `true` mientras se elige o se sube; otra llamada se ignora.
/// Se reinicia al cambiar la membresía activa.
@Riverpod(keepAlive: true)
class SubidaComprobante extends _$SubidaComprobante {
  @override
  bool build() {
    ref.watch(membresiaActivaProvider.select((m) => m?.id));
    return false;
  }

  /// Devuelve el aviso si no se pudo subir; `null` si quedó adjunto, si la
  /// persona canceló o si no hizo nada.
  Future<String?> adjuntar(OrigenImagen origen) async {
    if (state || ref.read(carritoBloqueadoProvider)) return null;
    final membresia = ref.read(membresiaActivaProvider);
    final idMembresia = membresia?.id;
    final distribuidorId = membresia?.distribuidorId;
    final clienteId = membresia?.clienteNegocioId;
    if (idMembresia == null || distribuidorId == null || clienteId == null) {
      return null;
    }
    // Nada de lo que sigue vale si entre tanto cambió la membresía.
    bool vigente() =>
        ref.mounted && ref.read(membresiaActivaProvider)?.id == idMembresia;

    state = true;
    try {
      final imagen = await ref.read(elegirImagenProvider)(origen);
      if (imagen == null || !vigente()) return null;
      final ruta = await ref
          .read(comprobantesRepositorioProvider)
          .subir(
            distribuidorId: distribuidorId,
            clienteId: clienteId,
            bytes: imagen.bytes,
            extension: imagen.extension,
            tipoMime: imagen.tipoMime,
          );
      if (!vigente()) return null;
      ref
          .read(opcionesPedidoActualesProvider.notifier)
          .fijar(
            ref
                .read(opcionesPedidoActualesProvider)
                .copyWith(comprobanteRuta: ruta),
          );
      return null;
    } catch (e, st) {
      developer.log(
        'No se pudo subir el comprobante de pago.',
        name: 'carrito',
        error: e,
        stackTrace: st,
      );
      return vigente() ? avisoComprobanteFallido : null;
    } finally {
      if (vigente()) state = false;
    }
  }
}
