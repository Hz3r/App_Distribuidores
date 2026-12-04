import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/rutas.dart';
import '../../../shared/fechas.dart';
import '../../../shared/lectura_vigente.dart';
import '../../../shared/tema_app.dart';
import '../../../shared/widgets/encabezado_pantalla.dart';
import '../../catalogo/presentation/widgets/mensaje_estado.dart';
import '../../inicio/presentation/inicio_providers.dart';
import '../domain/notificaciones_repositorio.dart';
import 'notificaciones_providers.dart';

/// "Notificaciones": los avisos de los pedidos de la bodega, del más nuevo
/// al más antiguo. Tocar uno lo marca como leído y abre su pedido.
class NotificacionesScreen extends ConsumerWidget {
  const NotificacionesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (:lectura, :notificaciones) = observarNotificaciones(ref);
    final ahora = ref.watch(relojProvider)();

    final Widget cuerpo;
    if (notificaciones == null) {
      cuerpo = lectura.mostrarError
          ? MensajeEstado(
              icono: Icons.cloud_off_outlined,
              mensaje: 'No pudimos cargar tus notificaciones.',
              accion: 'Reintentar',
              alAccion: () => ref.invalidate(notificacionesProvider),
            )
          : const Center(child: CircularProgressIndicator());
    } else if (notificaciones.isEmpty) {
      cuerpo = const MensajeEstado(
        icono: Icons.notifications_none,
        mensaje:
            'Aún no tienes notificaciones. Aquí te avisaremos cuando '
            'cambie el estado de tus pedidos.',
      );
    } else {
      cuerpo = RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(notificacionesProvider);
          try {
            await ref.read(notificacionesProvider.future);
          } catch (_) {
            // Se sigue mostrando lo que ya había.
          }
        },
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          itemCount: notificaciones.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (_, i) {
            final notificacion = notificaciones[i];
            return _TarjetaNotificacion(
              key: ValueKey('notificacion-${notificacion.id}'),
              notificacion: notificacion,
              ahora: ahora,
              alTocar: () => _abrir(context, ref, notificacion),
            );
          },
        ),
      );
    }

    final hayPorLeer = notificaciones != null && sinLeer(notificaciones) > 0;
    return Scaffold(
      backgroundColor: ColoresApp.fondoPantalla,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            EncabezadoPantalla(
              titulo: 'Notificaciones',
              rutaSiNoHayAtras: AppRutas.inicio,
              accion: hayPorLeer
                  ? TextButton(
                      onPressed: () => marcarNotificacionesLeidas(ref),
                      child: const Text('Marcar leídas'),
                    )
                  : null,
            ),
            Expanded(child: cuerpo),
          ],
        ),
      ),
    );
  }
}

/// Marca [notificacion] como leída y, si habla de un pedido, lo abre.
void _abrir(BuildContext context, WidgetRef ref, Notificacion notificacion) {
  if (!notificacion.leida) {
    marcarNotificacionesLeidas(ref, ids: [notificacion.id]);
  }
  final pedidoId = notificacion.pedidoId;
  if (pedidoId != null) context.go(AppRutas.detallePedido(pedidoId));
}

class _TarjetaNotificacion extends StatelessWidget {
  const _TarjetaNotificacion({
    required this.notificacion,
    required this.ahora,
    required this.alTocar,
    super.key,
  });

  final Notificacion notificacion;
  final DateTime ahora;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final suave = textos.bodyMedium?.copyWith(color: ColoresApp.textoSuave);
    final nueva = !notificacion.leida;
    return Material(
      color: nueva ? context.marca.suave : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radioApp),
        side: BorderSide(
          color: nueva ? context.marca.primario : ColoresApp.borde,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: alTocar,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                nueva
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_none,
                color: nueva ? context.marca.texto : ColoresApp.textoSuave,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      notificacion.titulo,
                      style: textos.bodyLarge?.copyWith(
                        fontWeight: nueva ? FontWeight.w800 : FontWeight.w600,
                      ),
                    ),
                    if (notificacion.cuerpo.trim().isNotEmpty)
                      Text(notificacion.cuerpo, style: textos.bodyMedium),
                    const SizedBox(height: 4),
                    Text(
                      '${fechaCorta(notificacion.creadoEn, ahora: ahora)}'
                      '${nueva ? ' · Nueva' : ''}',
                      style: suave,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
