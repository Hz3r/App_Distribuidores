import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/rutas.dart';
import '../../../shared/fechas.dart';
import '../../../shared/lectura_vigente.dart';
import '../../../shared/tema_app.dart';
import '../../../shared/widgets/avatar_persona.dart';
import '../../../shared/widgets/encabezado_pantalla.dart';
import '../../catalogo/presentation/widgets/mensaje_estado.dart';
import '../../inicio/domain/resumen_compras.dart' show desfaseZonaDistribuidor;
import '../../inicio/presentation/inicio_providers.dart';
import '../../perfil/domain/contacto.dart';
import '../../sesion/presentation/sesion_activa.dart';
import 'usuarios_negocio_providers.dart';

/// "Usuarios del negocio": las personas que entran a la app a nombre de la
/// bodega. Es de solo lectura: a una persona nueva la invita el
/// distribuidor, con un código para esta bodega.
class UsuariosNegocioScreen extends ConsumerWidget {
  const UsuariosNegocioScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membresia = ref.watch(membresiaActivaProvider);
    final (:lectura, :usuarios) = observarUsuariosNegocio(ref);
    final ahora = ref.watch(relojProvider)();
    final textos = Theme.of(context).textTheme;

    final Widget cuerpo;
    if (membresia == null || membresia.clienteNegocio == null) {
      // El router ya está llevando a otra pantalla (o es un repartidor).
      cuerpo = const SizedBox.shrink();
    } else if (usuarios != null) {
      final negocio = membresia.clienteNegocio!.nombreNegocio;
      cuerpo = ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text(
            usuarios.length == 1
                ? '1 persona hace pedidos a nombre de $negocio.'
                : '${usuarios.length} personas hacen pedidos a nombre de '
                      '$negocio.',
            style: textos.bodyMedium?.copyWith(color: ColoresApp.textoSuave),
          ),
          const SizedBox(height: 12),
          for (final usuario in usuarios) ...[
            _TarjetaUsuario(
              key: ValueKey('usuario-${usuario.perfilId}'),
              usuario: usuario,
              esYo: usuario.perfilId == membresia.perfilId,
              ahora: ahora,
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: ColoresApp.azulSuave,
              borderRadius: BorderRadius.circular(radioApp),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, color: ColoresApp.azul),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '¿Quieres que otra persona también haga pedidos? Pídele a '
                    'tu distribuidor un código de invitación para tu negocio.',
                    style: textos.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    } else if (lectura.mostrarError) {
      cuerpo = MensajeEstado(
        icono: Icons.cloud_off_outlined,
        mensaje: 'No pudimos cargar los usuarios de tu negocio.',
        accion: 'Reintentar',
        alAccion: () => ref.invalidate(usuariosNegocioProvider),
      );
    } else {
      cuerpo = const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      backgroundColor: ColoresApp.fondoPantalla,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const EncabezadoPantalla(
              titulo: 'Usuarios del negocio',
              rutaSiNoHayAtras: AppRutas.perfil,
            ),
            Expanded(child: cuerpo),
          ],
        ),
      ),
    );
  }
}

class _TarjetaUsuario extends StatelessWidget {
  const _TarjetaUsuario({
    required this.usuario,
    required this.esYo,
    required this.ahora,
    super.key,
  });

  final UsuarioNegocio usuario;
  final bool esYo;
  final DateTime ahora;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final suave = textos.bodyMedium?.copyWith(color: ColoresApp.textoSuave);
    final nombre = usuario.nombre.trim().isEmpty
        ? 'Sin nombre'
        : usuario.nombre.trim();
    final telefono = usuario.telefono?.trim() ?? '';
    final suspendida = usuario.estado == EstadoMembresia.suspendida;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radioApp),
        border: Border.all(color: ColoresApp.borde),
      ),
      child: Row(
        children: [
          AvatarPersona(
            iniciales: iniciales(usuario.nombre),
            avatarRuta: usuario.avatarRuta,
            radio: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  esYo ? '$nombre (tú)' : nombre,
                  style: textos.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (telefono.isNotEmpty) Text(telefono, style: suave),
                Text(
                  'Desde el ${fechaDia(usuario.desde.toUtc().add(desfaseZonaDistribuidor), ahora: ahora)}',
                  style: suave,
                ),
              ],
            ),
          ),
          if (suspendida)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: ColoresApp.fondoError,
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                'Suspendido',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: ColoresApp.error,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
