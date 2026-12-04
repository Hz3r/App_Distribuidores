import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../shared/lectura_vigente.dart';
import '../../pedidos/domain/autor_pedido.dart';
import '../../sesion/presentation/sesion_activa.dart';
import '../data/usuarios_negocio_repositorio_supabase.dart';
import '../domain/usuarios_negocio_repositorio.dart';

part 'usuarios_negocio_providers.g.dart';

/// Repositorio inyectable; las pruebas lo reemplazan con un doble.
@Riverpod(keepAlive: true)
UsuariosNegocioRepositorio usuariosNegocioRepositorio(Ref ref) =>
    UsuariosNegocioRepositorioSupabase(supabase);

/// Las personas de una bodega, con la identidad para la que se leyeron.
typedef UsuariosDeLaBodega = ({
  String distribuidorId,
  String clienteId,
  List<UsuarioNegocio> usuarios,
});

/// Las personas que entran a nombre de la bodega activa. Se vuelve a leer al
/// cambiar de distribuidor o de bodega y al invalidarlo. Sin una membresía
/// de bodega activa falla con [StateError]. Sin reintentos automáticos.
@Riverpod(retry: sinReintentos)
Future<UsuariosDeLaBodega> usuariosNegocio(Ref ref) async {
  final (:distribuidorId, :clienteId) = ref.watch(
    membresiaActivaProvider.select(
      (m) =>
          (distribuidorId: m?.distribuidorId, clienteId: m?.clienteNegocioId),
    ),
  );
  if (distribuidorId == null || clienteId == null) {
    throw StateError('No hay una bodega activa para leer sus usuarios.');
  }
  final usuarios = await ref
      .watch(usuariosNegocioRepositorioProvider)
      .listar(distribuidorId: distribuidorId);
  return (
    distribuidorId: distribuidorId,
    clienteId: clienteId,
    usuarios: usuarios,
  );
}

/// Los usuarios como los lee la pantalla: la [lectura] de
/// [usuariosNegocioProvider] y la lista, solo si es de la bodega activa.
({AsyncValue<UsuariosDeLaBodega> lectura, List<UsuarioNegocio>? usuarios})
observarUsuariosNegocio(WidgetRef ref) {
  final (:distribuidorId, :clienteId) = ref.watch(
    membresiaActivaProvider.select(
      (m) =>
          (distribuidorId: m?.distribuidorId, clienteId: m?.clienteNegocioId),
    ),
  );
  final lectura = ref.watch(usuariosNegocioProvider);
  return (
    lectura: lectura,
    usuarios: lectura
        .valorVigente(
          (u) => u.distribuidorId == distribuidorId && u.clienteId == clienteId,
        )
        ?.usuarios,
  );
}

/// Quién hizo un pedido creado por [creadoPor], para la persona con sesión
/// (ver [autorDePedido]). `null` mientras no se sabe quiénes son las personas
/// de la bodega, o si falló su lectura: el autor simplemente no se muestra.
AutorPedido? observarAutorDePedido(WidgetRef ref, String? creadoPor) {
  if (creadoPor == null) return null;
  return autorDePedido(
    creadoPor: creadoPor,
    miPerfilId: ref.watch(membresiaActivaProvider.select((m) => m?.perfilId)),
    usuarios: observarUsuariosNegocio(ref).usuarios,
  );
}
