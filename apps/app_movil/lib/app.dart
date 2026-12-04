import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'src/config/rutas.dart';
import 'src/features/notificaciones/domain/push.dart';
import 'src/features/notificaciones/presentation/control_push.dart';
import 'src/features/sesion/domain/acceso.dart';
import 'src/features/sesion/presentation/control_acceso.dart';
import 'src/features/sesion/presentation/sesion_activa.dart';
import 'src/router/app_router.dart';
import 'src/shared/tema_app.dart';

/// Raíz de la app móvil. El tema sale del `config_tema` del distribuidor
/// activo: el color que elige en su panel es el de la app de sus clientes.
class AppMovil extends ConsumerStatefulWidget {
  const AppMovil({super.key});

  @override
  ConsumerState<AppMovil> createState() => _AppMovilState();
}

class _AppMovilState extends ConsumerState<AppMovil> {
  final _avisos = GlobalKey<ScaffoldMessengerState>();

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);

    // El aviso de una carga (por ejemplo, un código que no vinculó) cuando
    // la persona entra a una zona con acceso. Sin membresías lo muestra la
    // pantalla sin acceso.
    ref.listen(controlAccesoProvider, (_, acceso) {
      if (acceso is! ConAcceso || acceso.membresias.isEmpty) return;
      final aviso = acceso.aviso;
      if (aviso == null) return;
      _avisos.currentState?.showSnackBar(SnackBar(content: Text(aviso)));
    });

    // Push: registra el dispositivo mientras hay sesión y, cuando la persona
    // toca un aviso, abre su pedido (o "Notificaciones").
    ref.listen(controlPushProvider, (_, apertura) {
      if (apertura == null) return;
      final ruta = rutaDeApertura(
        apertura,
        distribuidorActivo: ref.read(membresiaActivaProvider)?.distribuidorId,
      );
      if (ruta == AppRutas.notificaciones) {
        router.push(ruta);
      } else {
        router.go(ruta);
      }
    });

    return MaterialApp.router(
      title: 'Distribuidores',
      debugShowCheckedModeBanner: false,
      // Los colores del distribuidor con el que se está dentro; sin uno
      // (bienvenida, registro, ingreso), los de la app.
      theme: temaApp(
        ref.watch(
          membresiaActivaProvider.select((m) => m?.distribuidor?.configTema),
        ),
      ),
      scaffoldMessengerKey: _avisos,
      routerConfig: router,
    );
  }
}
