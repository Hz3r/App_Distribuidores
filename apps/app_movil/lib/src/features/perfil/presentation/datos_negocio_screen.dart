import 'dart:developer' as developer;

import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/rutas.dart';
import '../../../shared/tema_app.dart';
import '../../../shared/widgets/campo_etiquetado.dart';
import '../../catalogo/presentation/widgets/mensaje_estado.dart';
import '../../registro/domain/datos_registro.dart';
import '../../sesion/presentation/control_acceso.dart';
import '../../sesion/presentation/sesion_activa.dart';
import 'perfil_providers.dart';

const _mensajeVacio = 'Este dato no se puede dejar vacío.';
const _mensajeErrorGuardar =
    'No se pudieron guardar los datos. Inténtalo de nuevo.';

/// "Datos del negocio": la bodega completa su RUC o DNI (solo si está
/// vacío), dirección, referencia y teléfono, y cambia su propio nombre. El
/// nombre del negocio lo cambia el distribuidor. Un dato que ya tenía valor
/// no se puede dejar vacío (la base lo rechaza igual).
class DatosNegocioScreen extends ConsumerWidget {
  const DatosNegocioScreen({this.volverAlCarrito = false, super.key});

  /// Se llegó desde "Cambiar" en el carrito: al guardar, y con "atrás", se
  /// vuelve al carrito y no al perfil.
  final bool volverAlCarrito;

  /// Valor de `?volver=` que lleva de vuelta al carrito. Cualquier otro se
  /// ignora.
  static const valorVolverAlCarrito = 'carrito';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membresia = ref.watch(membresiaActivaProvider);
    final negocio = membresia?.clienteNegocio;
    final (:lectura, :perfil) = observarPerfil(ref);

    final Widget cuerpo;
    if (membresia == null || negocio == null) {
      // El router ya está llevando a otra pantalla (o es un repartidor).
      cuerpo = const SizedBox.shrink();
    } else if (perfil != null) {
      cuerpo = _Formulario(
        // Otra membresía es otro formulario; releer la misma no lo reinicia.
        key: ValueKey(membresia.id),
        distribuidorId: membresia.distribuidorId,
        negocio: negocio,
        nombreInicial: perfil.nombre,
        volverAlCarrito: volverAlCarrito,
      );
    } else if (lectura.hasError || lectura.hasValue) {
      cuerpo = MensajeEstado(
        icono: Icons.cloud_off_outlined,
        mensaje: 'No pudimos cargar tus datos.',
        accion: 'Reintentar',
        alAccion: () => ref.invalidate(miPerfilProvider),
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
            _Encabezado(volverAlCarrito: volverAlCarrito),
            Expanded(child: cuerpo),
          ],
        ),
      ),
    );
  }
}

class _Encabezado extends StatelessWidget {
  const _Encabezado({required this.volverAlCarrito});

  final bool volverAlCarrito;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 16, 4),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Volver',
            onPressed: () => _volver(context, volverAlCarrito),
            icon: const Icon(Icons.arrow_back),
          ),
          Expanded(
            child: Text(
              'Datos del negocio',
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(fontSize: 22),
            ),
          ),
        ],
      ),
    );
  }
}

/// Atrás: al carrito si se llegó desde él; si no, atrás, o al perfil si se
/// llegó directo.
void _volver(BuildContext context, bool volverAlCarrito) =>
    _irAtras(GoRouter.of(context), volverAlCarrito);

void _irAtras(GoRouter router, bool volverAlCarrito) {
  if (volverAlCarrito) {
    router.go(AppRutas.carrito);
  } else if (router.canPop()) {
    router.pop();
  } else {
    router.go(AppRutas.perfil);
  }
}

class _Formulario extends ConsumerStatefulWidget {
  const _Formulario({
    required this.distribuidorId,
    required this.negocio,
    required this.nombreInicial,
    required this.volverAlCarrito,
    super.key,
  });

  final String distribuidorId;
  final ClienteNegocio negocio;
  final String nombreInicial;
  final bool volverAlCarrito;

  @override
  ConsumerState<_Formulario> createState() => _FormularioState();
}

class _FormularioState extends ConsumerState<_Formulario> {
  final _formulario = GlobalKey<FormState>();
  final _nombreNegocio = TextEditingController();
  final _documento = TextEditingController();
  final _direccion = TextEditingController();
  final _referencia = TextEditingController();
  final _telefono = TextEditingController();
  final _nombre = TextEditingController();

  /// Lo que la bodega tenía al abrir la pantalla, sin espacios sobrantes.
  late final String _documentoInicial;
  late final String _direccionInicial;
  late final String _referenciaInicial;
  late final String _telefonoInicial;
  late final String _nombreInicial;

  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    final negocio = widget.negocio;
    _documentoInicial = negocio.documento?.trim() ?? '';
    _direccionInicial = negocio.direccion?.trim() ?? '';
    _referenciaInicial = negocio.referencia?.trim() ?? '';
    _telefonoInicial = negocio.telefono?.trim() ?? '';
    _nombreInicial = widget.nombreInicial.trim();
    _nombreNegocio.text = negocio.nombreNegocio;
    _documento.text = _documentoInicial;
    _direccion.text = _direccionInicial;
    _referencia.text = _referenciaInicial;
    _telefono.text = _telefonoInicial;
    _nombre.text = _nombreInicial;
  }

  @override
  void dispose() {
    for (final c in [
      _nombreNegocio,
      _documento,
      _direccion,
      _referencia,
      _telefono,
      _nombre,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Un dato que tenía valor no se puede dejar vacío.
  String? _noVacio(String inicial, String? valor) =>
      inicial.isNotEmpty && (valor ?? '').trim().isEmpty ? _mensajeVacio : null;

  /// Un teléfono nuevo debe ser un celular válido, como en el registro; uno
  /// que no cambió (o vacío) no se valida.
  String? _validarTelefono(String? valor) {
    final actual = (valor ?? '').trim();
    if (actual.isEmpty || actual == _telefonoInicial) return null;
    return validarTelefono(actual);
  }

  /// El texto de [controlador] si cambió respecto de [inicial]; si no,
  /// `null` (no se envía).
  String? _cambio(TextEditingController controlador, String inicial) {
    final actual = controlador.text.trim();
    return actual.isEmpty || actual == inicial ? null : actual;
  }

  Future<void> _guardar() async {
    if (_guardando || !_formulario.currentState!.validate()) return;
    final documento = _documentoInicial.isEmpty
        ? _cambio(_documento, _documentoInicial)
        : null;
    final direccion = _cambio(_direccion, _direccionInicial);
    final referencia = _cambio(_referencia, _referenciaInicial);
    final telefono = _cambio(_telefono, _telefonoInicial);
    final nombre = _cambio(_nombre, _nombreInicial);
    final hayDatos = [
      documento,
      direccion,
      referencia,
      telefono,
    ].any((d) => d != null);

    // Lo que se necesita después de los `await`, sin depender del widget.
    final router = GoRouter.of(context);
    final avisos = ScaffoldMessenger.of(context);
    final contenedor = ProviderScope.containerOf(context, listen: false);
    final repositorio = ref.read(perfilRepositorioProvider);
    final control = ref.read(controlAccesoProvider.notifier);

    if (!hayDatos && nombre == null) {
      _irAtras(router, widget.volverAlCarrito);
      return;
    }

    setState(() => _guardando = true);
    var datosGuardados = false;
    try {
      if (hayDatos) {
        await repositorio.completarDatos(
          distribuidorId: widget.distribuidorId,
          documento: documento,
          direccion: direccion,
          referencia: referencia,
          telefono: telefono,
        );
        datosGuardados = true;
      }
      if (nombre != null) await repositorio.guardarNombre(nombre);
    } catch (e, st) {
      developer.log(
        'No se pudieron guardar los datos del negocio.',
        name: 'perfil',
        error: e,
        stackTrace: st,
      );
      // Las dos escrituras no son atómicas: si los datos ya quedaron
      // guardados, el acceso se refresca igual para que se vean.
      if (datosGuardados) await _refrescarAcceso(control);
      if (mounted) setState(() => _guardando = false);
      avisos
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text(_mensajeErrorGuardar)));
      return;
    }

    await _refrescarAcceso(control);
    contenedor.invalidate(miPerfilProvider);
    avisos
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Datos guardados')));
    if (!mounted) return;
    _irAtras(router, widget.volverAlCarrito);
  }

  /// Ya está guardado: que no se pueda refrescar el acceso no lo deshace
  /// (se verá al volver a entrar), así que no se muestra como un fallo.
  Future<void> _refrescarAcceso(ControlAcceso control) async {
    try {
      await control.refrescarMembresias();
    } catch (e, st) {
      developer.log(
        'Los datos se guardaron, pero no se pudo refrescar el acceso.',
        name: 'perfil',
        error: e,
        stackTrace: st,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final documentoEditable = _documentoInicial.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Form(
            key: _formulario,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              children: [
                CampoEtiquetado(
                  etiqueta: 'Nombre del negocio',
                  controller: _nombreNegocio,
                  soloLectura: true,
                ),
                const SizedBox(height: 4),
                Text(
                  'Lo cambia tu distribuidor',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: ColoresApp.textoSuave),
                ),
                const SizedBox(height: 16),
                CampoEtiquetado(
                  etiqueta: 'RUC o DNI',
                  controller: _documento,
                  soloLectura: !documentoEditable,
                  pista: '20601234567',
                  teclado: TextInputType.number,
                  validator: documentoEditable
                      ? (v) => validarDocumento(v ?? '')
                      : null,
                ),
                const SizedBox(height: 16),
                CampoEtiquetado(
                  etiqueta: 'Dirección de entrega',
                  controller: _direccion,
                  pista: 'Av. Los Olivos 123, Comas',
                  teclado: TextInputType.streetAddress,
                  mayusculas: TextCapitalization.sentences,
                  autocompletar: const [AutofillHints.fullStreetAddress],
                  largoMaximo: 200,
                  validator: (v) => _noVacio(_direccionInicial, v),
                ),
                const SizedBox(height: 16),
                CampoEtiquetado(
                  etiqueta: 'Referencia',
                  controller: _referencia,
                  pista: 'Frente al parque',
                  mayusculas: TextCapitalization.sentences,
                  largoMaximo: 200,
                  validator: (v) => _noVacio(_referenciaInicial, v),
                ),
                const SizedBox(height: 16),
                CampoEtiquetado(
                  etiqueta: 'Teléfono',
                  controller: _telefono,
                  pista: '987 654 321',
                  teclado: TextInputType.phone,
                  autocompletar: const [AutofillHints.telephoneNumber],
                  largoMaximo: 20,
                  validator: (v) =>
                      _noVacio(_telefonoInicial, v) ?? _validarTelefono(v),
                ),
                const SizedBox(height: 16),
                CampoEtiquetado(
                  etiqueta: 'Tu nombre',
                  controller: _nombre,
                  pista: 'José Ramírez',
                  teclado: TextInputType.name,
                  mayusculas: TextCapitalization.words,
                  autocompletar: const [AutofillHints.name],
                  largoMaximo: 80,
                  accion: TextInputAction.done,
                  validator: (v) => validarNombre(v ?? ''),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: FilledButton(
            onPressed: _guardando ? null : _guardar,
            child: _guardando
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : const Text('Guardar'),
          ),
        ),
      ],
    );
  }
}
