import 'dart:developer' as developer;

import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/rutas.dart';
import '../../../shared/lectura_vigente.dart';
import '../../../shared/tema_app.dart';
import '../../../shared/widgets/campo_etiquetado.dart';
import '../../../shared/widgets/encabezado_pantalla.dart';
import '../../carrito/presentation/carrito_providers.dart';
import '../../catalogo/presentation/widgets/mensaje_estado.dart';
import '../../sesion/presentation/sesion_activa.dart';
import '../domain/direcciones_repositorio.dart';
import 'direcciones_providers.dart';

/// "Direcciones de entrega": la dirección del negocio (se edita en "Datos
/// del negocio") y las adicionales, que la bodega agrega, edita y borra. En
/// el carrito se elige a cuál va cada pedido.
class DireccionesScreen extends ConsumerWidget {
  const DireccionesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membresia = ref.watch(membresiaActivaProvider);
    final negocio = membresia?.clienteNegocio;
    final (:lectura, :direcciones) = observarDirecciones(ref);

    final Widget cuerpo;
    Widget? boton;
    if (membresia == null || negocio == null) {
      // El router ya está llevando a otra pantalla (o es un repartidor).
      cuerpo = const SizedBox.shrink();
    } else if (direcciones != null) {
      final lleno = direcciones.length >= maximoDirecciones;
      cuerpo = ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        children: [
          _TarjetaDireccion(
            icono: Icons.storefront_outlined,
            etiqueta: 'Dirección del negocio',
            direccion: negocio.direccion,
            referencia: negocio.referencia,
            acciones: TextButton(
              onPressed: () => context.go(AppRutas.datosNegocio),
              child: const Text('Editar'),
            ),
          ),
          for (final direccion in direcciones) ...[
            const SizedBox(height: 12),
            _TarjetaDireccion(
              key: ValueKey('direccion-${direccion.id}'),
              icono: Icons.location_on_outlined,
              etiqueta: direccion.etiqueta,
              direccion: direccion.direccion,
              referencia: direccion.referencia,
              acciones: _MenuDireccion(
                etiqueta: direccion.etiqueta,
                alEditar: () => _editar(context, ref, direccion),
                alEliminar: () => _eliminar(context, ref, direccion),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            lleno
                ? 'Llegaste al máximo de $maximoDirecciones direcciones '
                      'adicionales.'
                : 'En el carrito eliges a cuál de tus direcciones va cada '
                      'pedido.',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: ColoresApp.textoSuave),
          ),
        ],
      );
      boton = FilledButton.icon(
        onPressed: lleno
            ? null
            : () => _agregar(
                context,
                ref,
                distribuidorId: membresia.distribuidorId,
                clienteId: negocio.id,
              ),
        icon: const Icon(Icons.add),
        label: const Text('Agregar dirección'),
      );
    } else if (lectura.mostrarError) {
      cuerpo = MensajeEstado(
        icono: Icons.cloud_off_outlined,
        mensaje: 'No pudimos cargar tus direcciones.',
        accion: 'Reintentar',
        alAccion: () => ref.invalidate(direccionesEntregaProvider),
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
              titulo: 'Direcciones de entrega',
              rutaSiNoHayAtras: AppRutas.perfil,
            ),
            Expanded(child: cuerpo),
            if (boton != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: boton,
              ),
          ],
        ),
      ),
    );
  }
}

Future<void> _agregar(
  BuildContext context,
  WidgetRef ref, {
  required String distribuidorId,
  required String clienteId,
}) async {
  final repositorio = ref.read(direccionesRepositorioProvider);
  final avisos = ScaffoldMessenger.of(context);
  final guardada = await mostrarFormularioDireccion(
    context,
    alGuardar: (datos) => repositorio.crear(
      distribuidorId: distribuidorId,
      clienteId: clienteId,
      etiqueta: datos.etiqueta,
      direccion: datos.direccion,
      referencia: datos.referencia,
    ),
  );
  if (guardada == null) return;
  ref.invalidate(direccionesEntregaProvider);
  _avisar(avisos, 'Dirección agregada');
}

Future<void> _editar(
  BuildContext context,
  WidgetRef ref,
  DireccionEntrega actual,
) async {
  final repositorio = ref.read(direccionesRepositorioProvider);
  final avisos = ScaffoldMessenger.of(context);
  final guardada = await mostrarFormularioDireccion(
    context,
    actual: actual,
    alGuardar: (datos) => repositorio.actualizar(
      id: actual.id,
      etiqueta: datos.etiqueta,
      direccion: datos.direccion,
      referencia: datos.referencia,
    ),
  );
  if (guardada == null) return;
  // Si el pedido en curso iba a esta dirección, que vaya a la corregida.
  final opciones = ref.read(opcionesPedidoActualesProvider);
  if (opciones.direccion?.id == actual.id) {
    ref
        .read(opcionesPedidoActualesProvider.notifier)
        .fijar(opciones.copyWith(direccion: guardada));
  }
  ref.invalidate(direccionesEntregaProvider);
  _avisar(avisos, 'Dirección guardada');
}

Future<void> _eliminar(
  BuildContext context,
  WidgetRef ref,
  DireccionEntrega direccion,
) async {
  final repositorio = ref.read(direccionesRepositorioProvider);
  final avisos = ScaffoldMessenger.of(context);
  final confirmado = await showDialog<bool>(
    context: context,
    builder: (contexto) => AlertDialog(
      title: Text('¿Eliminar "${direccion.etiqueta}"?'),
      content: const Text(
        'Los pedidos que ya hiciste a esta dirección no cambian.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(contexto, false),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(contexto, true),
          child: const Text('Eliminar'),
        ),
      ],
    ),
  );
  if (confirmado != true) return;
  try {
    await repositorio.eliminar(direccion.id);
  } catch (e, st) {
    developer.log(
      'No se pudo eliminar la dirección de entrega.',
      name: 'direcciones',
      error: e,
      stackTrace: st,
    );
    _avisar(avisos, 'No se pudo eliminar la dirección. Inténtalo de nuevo.');
    return;
  }
  // El pedido en curso ya no puede ir a una dirección que no existe.
  final opciones = ref.read(opcionesPedidoActualesProvider);
  if (opciones.direccion?.id == direccion.id) {
    ref
        .read(opcionesPedidoActualesProvider.notifier)
        .fijar(opciones.copyWith(direccion: null));
  }
  ref.invalidate(direccionesEntregaProvider);
  _avisar(avisos, 'Dirección eliminada');
}

void _avisar(ScaffoldMessengerState avisos, String texto) => avisos
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(texto)));

/// Una dirección: su etiqueta, el texto y la referencia, con sus [acciones]
/// a la derecha.
class _TarjetaDireccion extends StatelessWidget {
  const _TarjetaDireccion({
    required this.icono,
    required this.etiqueta,
    required this.direccion,
    required this.referencia,
    required this.acciones,
    super.key,
  });

  final IconData icono;
  final String etiqueta;
  final String? direccion;
  final String? referencia;
  final Widget acciones;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final suave = textos.bodyMedium?.copyWith(color: ColoresApp.textoSuave);
    final direccion = this.direccion?.trim() ?? '';
    final referencia = this.referencia?.trim() ?? '';
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radioApp),
        border: Border.all(color: ColoresApp.borde),
      ),
      child: Row(
        children: [
          Icon(icono, color: context.marca.texto),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  etiqueta,
                  style: textos.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  direccion.isEmpty ? 'Sin dirección registrada' : direccion,
                  style: direccion.isEmpty ? suave : textos.bodyMedium,
                ),
                if (referencia.isNotEmpty)
                  Text('Ref.: $referencia', style: suave),
              ],
            ),
          ),
          acciones,
        ],
      ),
    );
  }
}

enum _AccionDireccion { editar, eliminar }

class _MenuDireccion extends StatelessWidget {
  const _MenuDireccion({
    required this.etiqueta,
    required this.alEditar,
    required this.alEliminar,
  });

  final String etiqueta;
  final VoidCallback alEditar;
  final VoidCallback alEliminar;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_AccionDireccion>(
      tooltip: 'Opciones de $etiqueta',
      onSelected: (accion) => switch (accion) {
        _AccionDireccion.editar => alEditar(),
        _AccionDireccion.eliminar => alEliminar(),
      },
      itemBuilder: (_) => const [
        PopupMenuItem(value: _AccionDireccion.editar, child: Text('Editar')),
        PopupMenuItem(
          value: _AccionDireccion.eliminar,
          child: Text('Eliminar'),
        ),
      ],
    );
  }
}

/// Lo que la persona escribe en el formulario de una dirección.
typedef DatosDireccion = ({
  String etiqueta,
  String direccion,
  String referencia,
});

/// Abre el formulario de una dirección (vacío, o con los datos de [actual])
/// y la guarda con [alGuardar]. Devuelve la dirección guardada; `null` si se
/// cerró sin guardar. Si [alGuardar] falla, el formulario sigue abierto con
/// lo escrito y avisa.
Future<DireccionEntrega?> mostrarFormularioDireccion(
  BuildContext context, {
  required Future<DireccionEntrega> Function(DatosDireccion datos) alGuardar,
  DireccionEntrega? actual,
}) {
  return showModalBottomSheet<DireccionEntrega>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    builder: (_) => _FormularioDireccion(actual: actual, alGuardar: alGuardar),
  );
}

class _FormularioDireccion extends StatefulWidget {
  const _FormularioDireccion({required this.actual, required this.alGuardar});

  final DireccionEntrega? actual;
  final Future<DireccionEntrega> Function(DatosDireccion datos) alGuardar;

  @override
  State<_FormularioDireccion> createState() => _FormularioDireccionState();
}

class _FormularioDireccionState extends State<_FormularioDireccion> {
  final _formulario = GlobalKey<FormState>();
  late final _etiqueta = TextEditingController(text: widget.actual?.etiqueta);
  late final _direccion = TextEditingController(text: widget.actual?.direccion);
  late final _referencia = TextEditingController(
    text: widget.actual?.referencia,
  );
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    _etiqueta.dispose();
    _direccion.dispose();
    _referencia.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_guardando || !_formulario.currentState!.validate()) return;
    final navegador = Navigator.of(context);
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      final guardada = await widget.alGuardar((
        etiqueta: _etiqueta.text,
        direccion: _direccion.text,
        referencia: _referencia.text,
      ));
      navegador.pop(guardada);
    } catch (e, st) {
      developer.log(
        'No se pudo guardar la dirección de entrega.',
        name: 'direcciones',
        error: e,
        stackTrace: st,
      );
      if (!mounted) return;
      setState(() {
        _guardando = false;
        _error = 'No se pudo guardar la dirección. Inténtalo de nuevo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final error = _error;
    return SafeArea(
      child: Padding(
        // Sube con el teclado.
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Form(
          key: _formulario,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.actual == null
                      ? 'Nueva dirección'
                      : 'Editar dirección',
                  style: textos.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 16),
                CampoEtiquetado(
                  etiqueta: 'Nombre',
                  controller: _etiqueta,
                  pista: 'Almacén',
                  mayusculas: TextCapitalization.sentences,
                  largoMaximo: largoMaximoEtiqueta,
                  validator: (v) => validarEtiqueta(v ?? ''),
                ),
                const SizedBox(height: 16),
                CampoEtiquetado(
                  etiqueta: 'Dirección',
                  controller: _direccion,
                  pista: 'Jr. Unión 456, Comas',
                  teclado: TextInputType.streetAddress,
                  mayusculas: TextCapitalization.sentences,
                  largoMaximo: largoMaximoDireccion,
                  validator: (v) => validarDireccion(v ?? ''),
                ),
                const SizedBox(height: 16),
                CampoEtiquetado(
                  etiqueta: 'Referencia (opcional)',
                  controller: _referencia,
                  pista: 'Portón verde',
                  mayusculas: TextCapitalization.sentences,
                  largoMaximo: largoMaximoDireccion,
                  accion: TextInputAction.done,
                ),
                if (error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    error,
                    style: textos.bodyMedium?.copyWith(color: ColoresApp.error),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _guardando ? null : _guardar,
                  child: _guardando
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                      : const Text('Guardar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
