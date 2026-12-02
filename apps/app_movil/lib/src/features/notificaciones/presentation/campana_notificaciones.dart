import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/rutas.dart';
import '../../../shared/tema_app.dart';
import '../../../shared/widgets/boton_circular.dart';
import '../domain/notificaciones_repositorio.dart';
import 'notificaciones_providers.dart';

/// La campana del inicio: abre "Notificaciones" y muestra cuántas hay sin
/// leer. Si no se pudieron leer, se ve sin número.
class CampanaNotificaciones extends ConsumerWidget {
  const CampanaNotificaciones({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificaciones = observarNotificaciones(ref).notificaciones;
    final pendientes = notificaciones == null ? 0 : sinLeer(notificaciones);
    final insignia = textoInsignia(pendientes);
    return BotonCircular(
      icono: Icons.notifications_none,
      tooltip: insignia == null
          ? 'Notificaciones'
          : 'Notificaciones: $pendientes sin leer',
      onPressed: () => context.push(AppRutas.notificaciones),
      child: insignia == null
          ? null
          : Badge(
              label: Text(insignia),
              backgroundColor: ColoresApp.error,
              child: const Icon(Icons.notifications_none, size: 22),
            ),
    );
  }
}
