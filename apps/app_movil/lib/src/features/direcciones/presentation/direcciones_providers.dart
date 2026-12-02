import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../shared/lectura_vigente.dart';
import '../../sesion/presentation/sesion_activa.dart';
import '../data/direcciones_repositorio_supabase.dart';
import '../domain/direcciones_repositorio.dart';

part 'direcciones_providers.g.dart';

/// Repositorio inyectable; las pruebas lo reemplazan con un doble.
@Riverpod(keepAlive: true)
DireccionesRepositorio direccionesRepositorio(Ref ref) =>
    DireccionesRepositorioSupabase(supabase);

/// Las direcciones de entrega de una bodega, con la identidad para la que se
/// leyeron.
typedef DireccionesDeLaBodega = ({
  String distribuidorId,
  String clienteId,
  List<DireccionEntrega> direcciones,
});

/// Direcciones de entrega adicionales de la bodega activa. Se vuelven a leer
/// al cambiar de distribuidor o de bodega y al invalidarlo. Sin una
/// membresía de bodega activa falla con [StateError]. Sin reintentos
/// automáticos.
@Riverpod(retry: sinReintentos)
Future<DireccionesDeLaBodega> direccionesEntrega(Ref ref) async {
  final (:distribuidorId, :clienteId) = ref.watch(
    membresiaActivaProvider.select(
      (m) =>
          (distribuidorId: m?.distribuidorId, clienteId: m?.clienteNegocioId),
    ),
  );
  if (distribuidorId == null || clienteId == null) {
    throw StateError('No hay una bodega activa para leer sus direcciones.');
  }
  final direcciones = await ref
      .watch(direccionesRepositorioProvider)
      .listar(distribuidorId: distribuidorId, clienteId: clienteId);
  return (
    distribuidorId: distribuidorId,
    clienteId: clienteId,
    direcciones: direcciones,
  );
}

/// Las direcciones como las lee una pantalla: la [lectura] de
/// [direccionesEntregaProvider] y las [direcciones], solo si son de la bodega
/// activa. Mientras llegan las de otra, [direcciones] es `null`.
({
  AsyncValue<DireccionesDeLaBodega> lectura,
  List<DireccionEntrega>? direcciones,
})
observarDirecciones(WidgetRef ref) {
  final (:distribuidorId, :clienteId) = ref.watch(
    membresiaActivaProvider.select(
      (m) =>
          (distribuidorId: m?.distribuidorId, clienteId: m?.clienteNegocioId),
    ),
  );
  final lectura = ref.watch(direccionesEntregaProvider);
  return (
    lectura: lectura,
    direcciones: lectura
        .valorVigente(
          (d) => d.distribuidorId == distribuidorId && d.clienteId == clienteId,
        )
        ?.direcciones,
  );
}
