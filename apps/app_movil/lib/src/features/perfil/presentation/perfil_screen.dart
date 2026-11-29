import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/rutas.dart';
import '../../../shared/tema_app.dart';
import '../../../shared/widgets/texto_ajustable.dart';
import '../../inicio/presentation/inicio_providers.dart';
import '../../pagos/presentation/abrir_pagos.dart';
import '../../pagos/presentation/cuenta_providers.dart';
import '../../sesion/domain/acceso.dart';
import '../../sesion/presentation/cerrar_sesion.dart';
import '../../sesion/presentation/control_acceso.dart';
import '../../sesion/presentation/sesion_activa.dart';
import '../domain/cifras_anio.dart';
import '../domain/contacto.dart';
import 'perfil_providers.dart';

/// Perfil de la persona. Con rol cliente: su bodega, las cifras del año,
/// "Datos del negocio", "Pagos y deuda", contactar al distribuidor, cambiar
/// de distribuidor (si tiene más de uno) y cerrar sesión. Con rol
/// repartidor, una versión reducida: su nombre, su distribuidor, cambiar de
/// distribuidor y cerrar sesión.
class PerfilScreen extends ConsumerWidget {
  const PerfilScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membresia = ref.watch(membresiaActivaProvider);
    // Sin membresía activa el router ya está llevando a otra pantalla.
    if (membresia == null) return const SizedBox.shrink();
    final esRepartidor = membresia.rol == RolMembresia.repartidor;
    final variasMembresias = ref.watch(
      controlAccesoProvider.select(
        (a) => a is ConAcceso && a.membresias.length > 1,
      ),
    );
    final persona = observarPerfil(ref).perfil?.nombre.trim() ?? '';
    final distribuidor = membresia.distribuidor?.nombreVisible ?? '';
    // La deuda solo se lee para la bodega: el repartidor no ve esta fila.
    final deuda = esRepartidor
        ? null
        : observarEstadoCuenta(ref).cuenta
              ?.estadoA(ref.watch(relojProvider)())
              .deudaCentimos;

    return Scaffold(
      backgroundColor: ColoresApp.fondoPantalla,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Text(
              'Mi perfil',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 16),
            if (esRepartidor)
              _TarjetaPerfil(
                iniciales: iniciales(persona),
                titulo: persona,
                detalle: 'Repartidor de $distribuidor',
              )
            else ...[
              _TarjetaPerfil(
                iniciales: iniciales(
                  membresia.clienteNegocio?.nombreNegocio ?? '',
                ),
                titulo: membresia.clienteNegocio?.nombreNegocio ?? '',
                lineaContacto: _lineaContacto(
                  persona,
                  membresia.clienteNegocio?.telefono,
                ),
                detalle: 'Cliente de $distribuidor',
                alEditar: () => context.go(AppRutas.datosNegocio),
              ),
              const SizedBox(height: 12),
              const _CifrasDelAnio(),
            ],
            const SizedBox(height: 16),
            _Lista(
              filas: [
                if (!esRepartidor) ...[
                  _Fila(
                    icono: Icons.storefront_outlined,
                    titulo: 'Datos del negocio',
                    alTocar: () => context.go(AppRutas.datosNegocio),
                  ),
                  _Fila(
                    icono: Icons.account_balance_wallet_outlined,
                    titulo: 'Pagos y deuda',
                    detalle: deuda != null && deuda > 0
                        ? deuda.formatoSoles
                        : null,
                    alTocar: () => abrirPagosYDeuda(context, ref),
                  ),
                  const _Fila(
                    icono: Icons.location_on_outlined,
                    titulo: 'Direcciones de entrega',
                    proximamente: true,
                  ),
                  const _Fila(
                    icono: Icons.group_outlined,
                    titulo: 'Usuarios del negocio',
                    proximamente: true,
                  ),
                  const _Fila(
                    icono: Icons.notifications_outlined,
                    titulo: 'Notificaciones',
                    proximamente: true,
                  ),
                  _Fila(
                    icono: Icons.support_agent_outlined,
                    titulo: 'Contactar a mi distribuidor',
                    alTocar: () =>
                        _contactar(context, ref, membresia.distribuidor),
                  ),
                ],
                if (variasMembresias)
                  _Fila(
                    icono: Icons.swap_horiz,
                    titulo: 'Cambiar de distribuidor',
                    alTocar: () => context.go(AppRutas.seleccionDistribuidor),
                  ),
                _Fila(
                  icono: Icons.logout,
                  titulo: 'Cerrar sesión',
                  destructiva: true,
                  alTocar: () => _cerrarSesion(context, ref),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// "José Ramírez · +51 987 654 321", o lo que haya de los dos.
String _lineaContacto(String persona, String? telefono) =>
    [persona, telefono?.trim() ?? ''].where((p) => p.isNotEmpty).join(' · ');

/// Abre la hoja con "Llamar" y "WhatsApp" y lanza lo que se elija.
Future<void> _contactar(
  BuildContext context,
  WidgetRef ref,
  Distribuidor? distribuidor,
) async {
  final abrir = ref.read(abrirEnlaceProvider);
  final avisos = ScaffoldMessenger.of(context);
  final telefono = distribuidor?.telefono;
  final enlace = await showModalBottomSheet<Uri>(
    context: context,
    builder: (_) => _HojaContacto(
      llamada: enlaceLlamada(telefono),
      whatsapp: enlaceWhatsapp(telefono),
    ),
  );
  if (enlace == null) return;
  var abierto = false;
  try {
    abierto = await abrir(enlace);
  } catch (_) {
    // Sin una app que lo abra, `launchUrl` puede lanzar: se avisa igual.
  }
  if (abierto) return;
  avisos
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(content: Text('No pudimos abrir la aplicación.')),
    );
}

/// Pide confirmación y, si se acepta, cierra la sesión.
Future<void> _cerrarSesion(BuildContext context, WidgetRef ref) async {
  final confirmada = await showDialog<bool>(
    context: context,
    builder: (contexto) => AlertDialog(
      title: const Text('¿Cerrar sesión?'),
      content: const Text('Tendrás que ingresar de nuevo para hacer pedidos.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(contexto, false),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(contexto, true),
          child: const Text('Cerrar sesión'),
        ),
      ],
    ),
  );
  if (confirmada != true || !context.mounted) return;
  await cerrarSesionConAviso(context, ref);
}

/// Círculo con iniciales, el nombre, una línea de contacto opcional y el
/// detalle (de qué distribuidor es). Con [alEditar], un lápiz a la derecha.
class _TarjetaPerfil extends StatelessWidget {
  const _TarjetaPerfil({
    required this.iniciales,
    required this.titulo,
    required this.detalle,
    this.lineaContacto = '',
    this.alEditar,
  });

  final String iniciales;
  final String titulo;
  final String lineaContacto;
  final String detalle;
  final VoidCallback? alEditar;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _decoracionTarjeta,
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: ColoresApp.azulSuave,
            child: Text(
              iniciales,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: ColoresApp.azul,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (titulo.isNotEmpty)
                  Text(
                    titulo,
                    style: texto.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                if (lineaContacto.isNotEmpty)
                  Text(
                    lineaContacto,
                    style: texto.bodyMedium?.copyWith(
                      color: ColoresApp.textoSuave,
                    ),
                  ),
                Text(
                  detalle,
                  style: texto.bodyMedium?.copyWith(
                    color: ColoresApp.textoSuave,
                  ),
                ),
              ],
            ),
          ),
          if (alEditar != null)
            IconButton(
              tooltip: 'Editar datos del negocio',
              onPressed: alEditar,
              icon: const Icon(Icons.edit_outlined),
            ),
        ],
      ),
    );
  }
}

/// Pedidos y compras del año. Mientras cargan, si fallan o si son de otra
/// bodega, muestran "—".
class _CifrasDelAnio extends ConsumerWidget {
  const _CifrasDelAnio();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cifras = observarCifras(ref).cifras;
    final anio = anioEnZona(ref.watch(relojProvider)());
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _Cifra(
            etiqueta: 'Pedidos en $anio',
            valor: cifras == null ? '—' : '${cifras.pedidos}',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _Cifra(
            etiqueta: 'Comprado en $anio',
            valor: cifras == null ? '—' : cifras.compradoCentimos.formatoSoles,
          ),
        ),
      ],
    );
  }
}

class _Cifra extends StatelessWidget {
  const _Cifra({required this.etiqueta, required this.valor});

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _decoracionTarjeta,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            etiqueta,
            style: texto.bodyMedium?.copyWith(color: ColoresApp.textoSuave),
          ),
          const SizedBox(height: 4),
          TextoAjustable(
            valor,
            style: texto.bodyLarge?.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

final _decoracionTarjeta = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.circular(radioApp),
  border: Border.all(color: ColoresApp.borde),
);

/// Las filas dentro de una sola tarjeta, separadas por una línea.
class _Lista extends StatelessWidget {
  const _Lista({required this.filas});

  final List<_Fila> filas;

  @override
  Widget build(BuildContext context) {
    // `Material` y no un `Container` con color: el `ListTile` pinta su fondo
    // y su efecto al tocar en el `Material` más cercano.
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radioApp),
        side: const BorderSide(color: ColoresApp.borde),
      ),
      child: Column(
        children: [
          for (var i = 0; i < filas.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: ColoresApp.borde),
            filas[i],
          ],
        ],
      ),
    );
  }
}

/// Una fila de la lista. Con [proximamente] queda deshabilitada y lo dice;
/// con [destructiva], se ve en rojo; con [detalle], lo muestra a la derecha.
class _Fila extends StatelessWidget {
  const _Fila({
    required this.icono,
    required this.titulo,
    this.alTocar,
    this.detalle,
    this.proximamente = false,
    this.destructiva = false,
  });

  final IconData icono;
  final String titulo;
  final VoidCallback? alTocar;
  final String? detalle;
  final bool proximamente;
  final bool destructiva;

  @override
  Widget build(BuildContext context) {
    final color = destructiva ? ColoresApp.error : ColoresApp.texto;
    return ListTile(
      enabled: !proximamente,
      onTap: proximamente ? null : alTocar,
      leading: Icon(icono, color: proximamente ? ColoresApp.textoSuave : color),
      title: Text(
        titulo,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: proximamente ? ColoresApp.textoSuave : color,
        ),
      ),
      trailing: proximamente
          ? const Text(
              'Próximamente',
              style: TextStyle(fontSize: 12, color: ColoresApp.textoSuave),
            )
          : (destructiva
                ? null
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (detalle != null)
                        Text(
                          detalle!,
                          key: const ValueKey('monto-deuda'),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: ColoresApp.texto,
                          ),
                        ),
                      const Icon(Icons.chevron_right),
                    ],
                  )),
    );
  }
}

/// La hoja de "Contactar a mi distribuidor": cada opción solo si hay un
/// enlace; sin ninguno, avisa que no hay teléfono. Devuelve el enlace
/// elegido.
class _HojaContacto extends StatelessWidget {
  const _HojaContacto({required this.llamada, required this.whatsapp});

  final Uri? llamada;
  final Uri? whatsapp;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (llamada == null && whatsapp == null)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Tu distribuidor aún no registró un teléfono'),
              ),
            if (llamada case final enlace?)
              ListTile(
                leading: const Icon(Icons.call_outlined),
                title: const Text('Llamar'),
                onTap: () => Navigator.pop(context, enlace),
              ),
            if (whatsapp case final enlace?)
              ListTile(
                leading: const Icon(Icons.chat_outlined),
                title: const Text('WhatsApp'),
                onTap: () => Navigator.pop(context, enlace),
              ),
          ],
        ),
      ),
    );
  }
}
