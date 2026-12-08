/// Lo que `app_unica` necesita de la app del cliente para abrirla según la
/// cuenta: la app, su control de acceso (con el ingreso y los códigos de
/// invitación) y el push. Nada más de `src` se usa desde fuera.
library;

export 'app.dart' show AppMovil;
export 'src/features/notificaciones/presentation/control_push.dart'
    show controlPushProvider;
export 'src/features/sesion/data/membresias_repositorio_supabase.dart'
    show MembresiasRepositorioSupabase;
export 'src/features/sesion/domain/acceso.dart';
export 'src/features/sesion/domain/membresias_repositorio.dart';
export 'src/features/sesion/presentation/control_acceso.dart'
    show ControlAcceso, controlAccesoProvider, membresiasRepositorioProvider;
