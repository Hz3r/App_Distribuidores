import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../config/rutas.dart';
import '../features/auth/presentation/ingreso_screen.dart';
import '../features/carrito/presentation/carrito_screen.dart';
import '../features/catalogo/presentation/catalogo_screen.dart';
import '../features/catalogo/presentation/detalle_producto_screen.dart';
import '../features/direcciones/presentation/direcciones_screen.dart';
import '../features/notificaciones/presentation/notificaciones_screen.dart';
import '../features/pagos/presentation/pagos_screen.dart';
import '../features/perfil/presentation/datos_negocio_screen.dart';
import '../features/perfil/presentation/perfil_screen.dart';
import '../features/registro/domain/argumentos_registro.dart';
import '../features/registro/domain/codigo_por_canjear.dart';
import '../features/registro/presentation/bienvenida_screen.dart';
import '../features/registro/presentation/codigo_screen.dart';
import '../features/registro/presentation/registro_screen.dart';
import '../features/registro/presentation/revisa_correo_screen.dart';
import '../features/inicio/presentation/inicio_screen.dart';
import '../features/pedidos/presentation/detalle_pedido_screen.dart';
import '../features/pedidos/presentation/pedido_enviado_screen.dart';
import '../features/pedidos/presentation/pedidos_screen.dart';
import '../features/repartidor/presentation/repartidor_screen.dart';
import '../features/seleccion_distribuidor/presentation/seleccion_distribuidor_screen.dart';
import '../features/sesion/presentation/cargando_screen.dart';
import '../features/sesion/presentation/control_acceso.dart';
import '../features/sesion/presentation/error_acceso_screen.dart';
import '../features/usuarios_negocio/presentation/usuarios_negocio_screen.dart';
import '../shared/widgets/sin_rol_screen.dart';
import 'destino.dart';
import 'estructura_cliente.dart';

part 'app_router.g.dart';

/// Avisa a go_router que vuelva a evaluar `redirect`.
class _Refresco extends ChangeNotifier {
  void avisar() => notifyListeners();
}

@riverpod
GoRouter appRouter(Ref ref) {
  final refresco = _Refresco();
  // `listen`, no `watch`: el router no se reconstruye; solo re-evalúa
  // `redirect` cuando cambia el acceso.
  ref.listen(controlAccesoProvider, (_, _) => refresco.avisar());

  // Navegador raíz: lo que se abre en él (el detalle de producto) cubre la
  // barra inferior.
  final raiz = GlobalKey<NavigatorState>(debugLabel: 'raiz');

  final router = GoRouter(
    navigatorKey: raiz,
    initialLocation: AppRutas.bienvenida,
    refreshListenable: refresco,
    redirect: (context, state) {
      return destinoRedireccion(
        acceso: ref.read(controlAccesoProvider),
        ubicacion: state.matchedLocation,
      );
    },
    routes: [
      GoRoute(
        path: AppRutas.bienvenida,
        builder: (_, _) => const BienvenidaScreen(),
      ),
      GoRoute(path: AppRutas.codigo, builder: (_, _) => const CodigoScreen()),
      GoRoute(
        path: AppRutas.registro,
        // Sin el código validado no hay nada que registrar.
        redirect: (_, state) =>
            state.extra is ArgumentosRegistro ? null : AppRutas.codigo,
        builder: (_, state) =>
            RegistroScreen(argumentos: state.extra! as ArgumentosRegistro),
      ),
      GoRoute(
        path: AppRutas.revisaCorreo,
        // Recibe el correo por `extra`; sin él, la pantalla dice "tu correo".
        builder: (_, state) => RevisaCorreoScreen(
          correo: state.extra is String ? state.extra! as String : null,
        ),
      ),
      GoRoute(
        path: AppRutas.auth,
        // Desde el registro recibe el código por canjear al ingresar.
        builder: (_, state) => IngresoScreen(
          codigoPorCanjear: state.extra is CodigoPorCanjear
              ? state.extra! as CodigoPorCanjear
              : null,
        ),
      ),
      GoRoute(
        path: AppRutas.cargando,
        builder: (_, _) => const CargandoScreen(),
      ),
      GoRoute(
        path: AppRutas.errorAcceso,
        builder: (_, _) => const ErrorAccesoScreen(),
      ),
      GoRoute(path: AppRutas.sinRol, builder: (_, _) => const SinRolScreen()),
      GoRoute(
        path: AppRutas.seleccionDistribuidor,
        builder: (_, _) => const SeleccionDistribuidorScreen(),
      ),
      // "Pedido enviado": de primer nivel, sin barra inferior. Va antes que
      // la zona con pestañas para que ningún `/pedidos/:id` la capture.
      GoRoute(
        path: AppRutas.plantillaPedidoEnviado,
        builder: (_, state) => PedidoEnviadoScreen(
          pedidoId: state.pathParameters['id']!,
          eraPedidoAnterior:
              state.uri.queryParameters[AppRutas.parametroAnterior] == '1',
        ),
      ),
      // "Notificaciones": de primer nivel, por encima de la barra inferior.
      GoRoute(
        path: AppRutas.notificaciones,
        builder: (_, _) => const NotificacionesScreen(),
      ),
      // Zona de la bodega con la barra inferior: una rama por pestaña, cada
      // una con su propia pila.
      StatefulShellRoute.indexedStack(
        builder: (_, _, navegacion) =>
            EstructuraCliente(navegacion: navegacion),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRutas.inicio,
                builder: (_, _) => const InicioScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRutas.catalogo,
                builder: (_, _) => const CatalogoScreen(),
                routes: [
                  GoRoute(
                    path: 'producto/:id',
                    parentNavigatorKey: raiz,
                    builder: (_, state) => DetalleProductoScreen(
                      productoId: state.pathParameters['id']!,
                    ),
                    routes: [
                      // El carrito encima del detalle: un `push` a la
                      // pestaña del carrito no cabe (el detalle está fuera
                      // de la barra), y un `go` descartaría el detalle.
                      GoRoute(
                        path: 'carrito',
                        parentNavigatorKey: raiz,
                        builder: (_, _) => const CarritoScreen(),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRutas.carrito,
                builder: (_, _) => const CarritoScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRutas.pedidos,
                builder: (_, _) => const PedidosScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (_, state) => DetallePedidoScreen(
                      pedidoId: state.pathParameters['id']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRutas.perfil,
                builder: (_, _) => const PerfilScreen(),
                routes: [
                  GoRoute(
                    path: 'datos',
                    builder: (_, state) => DatosNegocioScreen(
                      volverAlCarrito:
                          state.uri.queryParameters['volver'] ==
                          DatosNegocioScreen.valorVolverAlCarrito,
                    ),
                  ),
                  GoRoute(
                    path: 'direcciones',
                    builder: (_, _) => const DireccionesScreen(),
                  ),
                  GoRoute(
                    path: 'usuarios',
                    builder: (_, _) => const UsuariosNegocioScreen(),
                  ),
                  GoRoute(
                    path: 'pagos',
                    builder: (_, _) => const PagosScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRutas.repartidor,
        builder: (_, _) => const RepartidorScreen(),
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresco.dispose();
  });
  return router;
}
