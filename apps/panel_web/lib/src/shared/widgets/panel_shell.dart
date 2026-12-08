import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/menu.dart';
import '../../config/rutas.dart';
import '../../config/tema_panel.dart';
import '../../features/pedidos/domain/flujo_pedido.dart';
import '../../features/pedidos/domain/pedidos_en_vivo.dart';
import '../../features/pedidos/presentation/avisos_pedidos_nuevos.dart';
import '../../features/pedidos/presentation/pedidos_providers.dart';
import '../../features/sesion/domain/acceso.dart';
import '../../features/sesion/presentation/cerrar_sesion.dart';
import '../../features/sesion/presentation/control_acceso.dart';
import '../textos.dart';

/// Marco del panel: menú lateral fijo en pantallas anchas y cajón en
/// pantallas angostas, con la sección actual a la derecha.
class PanelShell extends ConsumerWidget {
  const PanelShell({required this.ubicacion, required this.child, super.key});

  /// Ruta actual, para marcar la sección activa del menú.
  final String ubicacion;

  /// Contenido de la sección.
  final Widget child;

  static const double anchoMenu = 248;

  /// Desde este ancho el menú queda fijo; por debajo es un cajón.
  static const double anchoMenuFijo = 960;

  /// Título de la pestaña del navegador (el mismo de `MaterialApp`).
  static const String titulo = 'Panel del distribuidor';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paleta = PaletaPanel.de(context);
    final acceso = ref.watch(controlAccesoProvider);
    final activa = acceso is ConAcceso ? acceso.activa : null;
    final variosDistribuidores =
        acceso is ConAcceso && acceso.membresias.length > 1;

    final porConfirmar = activa == null
        ? 0
        : ref.watch(
            conteoPedidosProvider.select(
              (c) => c.value?[GrupoPedidos.porConfirmar] ?? 0,
            ),
          );

    final menu = _MenuLateral(
      ubicacion: ubicacion,
      membresia: activa,
      puedeCambiarDistribuidor: variosDistribuidores,
      correo: ref.watch(autenticacionProvider).correoActual,
      porConfirmar: porConfirmar,
    );
    final contenido = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (activa?.distribuidor case final distribuidor?)
          _AvisoEstado(estado: distribuidor.estado),
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(gradient: paleta.fondoDePagina),
                child: child,
              ),
              // Escucha los pedidos en vivo mientras el panel está abierto
              // y avisa, encima de la sección, cada uno que llega.
              const AvisosPedidosNuevos(),
            ],
          ),
        ),
      ],
    );

    final pantalla = LayoutBuilder(
      builder: (context, limites) {
        if (limites.maxWidth >= anchoMenuFijo) {
          return Scaffold(
            body: Row(
              children: [
                SizedBox(width: anchoMenu, child: menu),
                Expanded(
                  child: _VolverAlDashboard(
                    ubicacion: ubicacion,
                    child: SafeArea(left: false, child: contenido),
                  ),
                ),
              ],
            ),
          );
        }
        return Scaffold(
          appBar: AppBar(
            // El nombre del negocio, no el de la sección: la sección ya
            // pone su propio título debajo.
            title: Text(activa?.distribuidor?.nombreVisible ?? 'Panel'),
            shape: const Border(
              bottom: BorderSide(color: ColoresPanel.neutro200),
            ),
          ),
          drawer: Drawer(
            width: anchoMenu,
            shape: const RoundedRectangleBorder(),
            child: menu,
          ),
          body: _VolverAlDashboard(
            ubicacion: ubicacion,
            // La barra inferior del teléfono no tapa el final de la sección.
            child: SafeArea(top: false, child: contenido),
          ),
        );
      },
    );
    // Los pedidos por confirmar, también en la pestaña del navegador.
    return Title(
      title: tituloConPendientes(titulo, porConfirmar),
      color: paleta.primario900,
      child: pantalla,
    );
  }
}

/// Botón atrás de Android: de una sección al Dashboard, y desde ahí sale de la
/// app. Sin esto la cerraría desde cualquiera, porque las secciones no se
/// apilan. Una pantalla abierta encima (la ficha de un cliente, un diálogo) se
/// cierra antes, como siempre. En la web no interviene.
class _VolverAlDashboard extends StatelessWidget {
  const _VolverAlDashboard({required this.ubicacion, required this.child});

  final String ubicacion;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: ubicacion == AppRutas.dashboard,
      onPopInvokedWithResult: (salio, _) {
        if (salio) return;
        final marco = Scaffold.maybeOf(context);
        if (marco != null && marco.isDrawerOpen) {
          marco.closeDrawer();
        } else {
          context.go(AppRutas.dashboard);
        }
      },
      child: child,
    );
  }
}

/// Aviso fijo cuando el distribuidor no puede recibir pedidos nuevos.
class _AvisoEstado extends StatelessWidget {
  const _AvisoEstado({required this.estado});

  final EstadoDistribuidor estado;

  @override
  Widget build(BuildContext context) {
    final mensaje = switch (estado) {
      EstadoDistribuidor.suspendido =>
        'Tu cuenta está suspendida: tus clientes no pueden hacer pedidos '
            'nuevos. Regulariza tu suscripción para reactivarla.',
      EstadoDistribuidor.cancelado =>
        'Tu cuenta está cancelada: tus clientes no pueden hacer pedidos '
            'nuevos.',
      EstadoDistribuidor.prueba || EstadoDistribuidor.activo => null,
    };
    if (mensaje == null) return const SizedBox.shrink();

    return Container(
      color: ColoresPanel.aviso100,
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: ColoresPanel.aviso500),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              mensaje,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: ColoresPanel.neutro900),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuLateral extends ConsumerWidget {
  const _MenuLateral({
    required this.ubicacion,
    required this.membresia,
    required this.puedeCambiarDistribuidor,
    required this.correo,
    required this.porConfirmar,
  });

  final String ubicacion;
  final Membresia? membresia;
  final bool puedeCambiarDistribuidor;
  final String? correo;

  /// Pedidos por confirmar, para la insignia de Pedidos.
  final int porConfirmar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paleta = PaletaPanel.de(context);
    final rol = membresia?.rol;
    final distribuidor = membresia?.distribuidor;
    final actual = seccionDe(ubicacion);

    void ir(String ruta) {
      Scaffold.maybeOf(context)?.closeDrawer();
      GoRouter.maybeOf(context)?.go(ruta);
    }

    return Material(
      color: paleta.primario900,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Marca(
                nombre: distribuidor?.nombreVisible ?? 'Panel',
                logoUrl: distribuidor?.configTema.logoUrl,
                estado: distribuidor == null
                    ? null
                    : estadoDistribuidorLegible(distribuidor.estado),
                alCambiar: puedeCambiarDistribuidor
                    ? () => ir(AppRutas.seleccionDistribuidor)
                    : null,
              ),
              const SizedBox(height: 20),
              const Padding(
                padding: EdgeInsets.only(left: 12, bottom: 6),
                child: Text(
                  'MENÚ',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.7,
                    color: ColoresPanel.neutro500,
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    for (final seccion in seccionesPanel)
                      if (rol != null &&
                          seccion.enMenu &&
                          seccion.visiblePara(rol))
                        _ItemMenu(
                          seccion: seccion,
                          activo: seccion == actual,
                          alTocar: () => ir(seccion.ruta),
                          insignia: seccion.ruta == AppRutas.pedidos
                              ? porConfirmar
                              : 0,
                        ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _Usuario(
                correo: correo,
                rol: rol == null ? null : rolLegible(rol),
                activo: actual?.ruta == AppRutas.cuenta,
                alAbrirCuenta: () => ir(AppRutas.cuenta),
                alCerrarSesion: () => cerrarSesionConAviso(context, ref),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Marca extends StatelessWidget {
  const _Marca({
    required this.nombre,
    required this.logoUrl,
    required this.estado,
    required this.alCambiar,
  });

  final String nombre;
  final String? logoUrl;
  final String? estado;
  final VoidCallback? alCambiar;

  @override
  Widget build(BuildContext context) {
    final paleta = PaletaPanel.de(context);
    final estado = this.estado;
    final logoUrl = this.logoUrl;
    // Sobre el recuadro del color secundario, el tono oscuro del menú: el
    // mismo par que la insignia de pedidos, que siempre se lee.
    final icono = Icon(
      Icons.storefront_outlined,
      size: 20,
      color: paleta.primario900,
    );
    final fila = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: logoUrl == null
                  ? paleta.acentoSobreOscuro
                  : ColoresPanel.blanco,
              borderRadius: BorderRadius.circular(10),
            ),
            padding: EdgeInsets.all(logoUrl == null ? 8 : 3),
            clipBehavior: Clip.antiAlias,
            child: logoUrl == null
                ? icono
                : Image.network(
                    logoUrl,
                    fit: BoxFit.contain,
                    semanticLabel: 'Logo de $nombre',
                    // Si el logo no carga, el ícono de siempre.
                    errorBuilder: (_, _, _) => ColoredBox(
                      color: paleta.acentoSobreOscuro,
                      child: Center(child: icono),
                    ),
                  ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nombre,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: ColoresPanel.blanco,
                  ),
                ),
                if (estado != null)
                  Text(
                    estado,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: paleta.acentoSobreOscuro,
                    ),
                  ),
              ],
            ),
          ),
          if (alCambiar != null)
            const Icon(
              Icons.unfold_more_rounded,
              size: 18,
              color: ColoresPanel.neutro300,
            ),
        ],
      ),
    );

    if (alCambiar == null) return fila;
    return Tooltip(
      message: 'Cambiar de distribuidor',
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: alCambiar,
        child: fila,
      ),
    );
  }
}

class _ItemMenu extends StatelessWidget {
  const _ItemMenu({
    required this.seccion,
    required this.activo,
    required this.alTocar,
    this.insignia = 0,
  });

  final SeccionPanel seccion;
  final bool activo;
  final VoidCallback alTocar;

  /// Cuántos pendientes tiene la sección (0 = sin insignia).
  final int insignia;

  @override
  Widget build(BuildContext context) {
    final paleta = PaletaPanel.de(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Semantics(
        selected: activo,
        button: true,
        label: insignia > 0
            ? '${seccion.etiqueta}, $insignia por confirmar'
            : null,
        excludeSemantics: insignia > 0,
        child: Material(
          color: activo ? paleta.primario700 : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: alTocar,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Icon(
                    seccion.icono,
                    size: 20,
                    color: activo
                        ? paleta.acentoSobreOscuro
                        : ColoresPanel.neutro300,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      seccion.etiqueta,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: activo ? FontWeight.w600 : FontWeight.w400,
                        color: activo
                            ? ColoresPanel.blanco
                            : ColoresPanel.neutro300,
                      ),
                    ),
                  ),
                  if (insignia > 0)
                    Container(
                      constraints: const BoxConstraints(minWidth: 22),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: paleta.acentoSobreOscuro,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        insignia > 99 ? '99+' : '$insignia',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: paleta.primario900,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Usuario extends StatelessWidget {
  const _Usuario({
    required this.correo,
    required this.rol,
    required this.activo,
    required this.alAbrirCuenta,
    required this.alCerrarSesion,
  });

  final String? correo;
  final String? rol;

  /// `true` si Mi cuenta es la sección abierta.
  final bool activo;
  final VoidCallback alAbrirCuenta;
  final VoidCallback alCerrarSesion;

  @override
  Widget build(BuildContext context) {
    final paleta = PaletaPanel.de(context);
    final correo = this.correo;
    final rol = this.rol;
    final inicial = (correo == null || correo.isEmpty)
        ? '?'
        : correo[0].toUpperCase();
    // Abierta, la tarjeta va sobre el color principal; si no, sobre su tono
    // oscuro. Con una marca clara el texto pasa a oscuro para leerse.
    final sobreClaro = activo && paleta.sobrePrimario != ColoresPanel.blanco;
    final fuerte = sobreClaro ? paleta.sobrePrimario : ColoresPanel.blanco;
    final tenue = sobreClaro ? ColoresPanel.neutro700 : ColoresPanel.neutro300;

    return Material(
      color: activo ? paleta.primario500 : paleta.primario700,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          children: [
            Expanded(
              child: Tooltip(
                message: 'Mi cuenta',
                child: Semantics(
                  button: true,
                  selected: activo,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: alAbrirCuenta,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 4, 4, 4),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: paleta.primario500,
                            child: Text(
                              inicial,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: paleta.sobrePrimario,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  correo ?? 'Sesión iniciada',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: fuerte,
                                  ),
                                ),
                                if (rol != null)
                                  Text(
                                    rol,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: tenue,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Cerrar sesión',
              onPressed: alCerrarSesion,
              icon: Icon(Icons.logout_rounded, size: 18, color: tenue),
            ),
          ],
        ),
      ),
    );
  }
}
