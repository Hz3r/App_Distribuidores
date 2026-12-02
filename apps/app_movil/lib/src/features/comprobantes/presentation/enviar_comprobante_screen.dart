import 'dart:developer' as developer;

import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/tema_app.dart';
import '../../../shared/widgets/campo_etiquetado.dart';
import '../../pedidos/domain/clave_idempotencia.dart';
import '../../pedidos/presentation/pedidos_providers.dart';
import '../domain/aviso_pago.dart';
import '../domain/foto_comprobante.dart';
import 'comprobantes_providers.dart';

/// "Ya pagué": la bodega avisa que pagó [pedido] por Yape, Plin o
/// transferencia, con la foto del comprobante, cuánto pagó y, si quiere, el
/// número de operación. Al enviarlo se cierra devolviendo `true`. El pago
/// queda registrado recién cuando el distribuidor lo confirma.
class EnviarComprobanteScreen extends ConsumerStatefulWidget {
  const EnviarComprobanteScreen({required this.pedido, super.key});

  final Pedido pedido;

  @override
  ConsumerState<EnviarComprobanteScreen> createState() =>
      _EnviarComprobanteScreenState();
}

class _EnviarComprobanteScreenState
    extends ConsumerState<EnviarComprobanteScreen> {
  final _formulario = GlobalKey<FormState>();
  late final TextEditingController _monto;
  final _operacion = TextEditingController();
  late MetodoPago _metodo;

  FotoComprobante? _foto;

  /// Ruta de [_foto] en el bucket, una vez subida: si después falla el
  /// aviso, al reintentar no se vuelve a subir.
  String? _rutaSubida;
  bool _eligiendo = false;
  bool _enviando = false;
  String? _errorFoto;
  String? _error;

  @override
  void initState() {
    super.initState();
    _monto = TextEditingController(
      text: montoEditable(widget.pedido.saldoPendienteCentimos),
    );
    _metodo = metodoSugerido(widget.pedido);
  }

  @override
  void dispose() {
    _monto.dispose();
    _operacion.dispose();
    super.dispose();
  }

  Future<void> _elegirFoto() async {
    if (_eligiendo || _enviando) return;
    final origen = await showModalBottomSheet<OrigenFoto>(
      context: context,
      showDragHandle: true,
      builder: (contexto) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Tomar una foto'),
              onTap: () => Navigator.of(contexto).pop(OrigenFoto.camara),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Elegir de la galería'),
              onTap: () => Navigator.of(contexto).pop(OrigenFoto.galeria),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (origen == null || !mounted) return;
    setState(() => _eligiendo = true);
    try {
      final foto = await ref.read(selectorFotoProvider).elegir(origen);
      if (!mounted || foto == null) return;
      setState(() {
        _foto = foto;
        _rutaSubida = null;
        _errorFoto = null;
      });
    } on FotoNoValida catch (e) {
      if (mounted) setState(() => _errorFoto = e.mensaje);
    } catch (e, st) {
      developer.log(
        'No se pudo elegir la foto del comprobante.',
        name: 'comprobantes',
        error: e,
        stackTrace: st,
      );
      if (mounted) {
        setState(
          () => _errorFoto =
              'No pudimos abrir la cámara ni la galería. Revisa los '
              'permisos de la app.',
        );
      }
    } finally {
      if (mounted) setState(() => _eligiendo = false);
    }
  }

  Future<void> _enviar() async {
    if (_enviando) return;
    final foto = _foto;
    final datosValidos = _formulario.currentState?.validate() ?? false;
    if (foto == null) {
      setState(() => _errorFoto = 'Agrega la foto del comprobante.');
      return;
    }
    if (!datosValidos) return;
    final pedido = widget.pedido;
    final repositorio = ref.read(comprobantesRepositorioProvider);
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      final ruta = _rutaSubida ??= await repositorio.subirFoto(
        distribuidorId: pedido.distribuidorId,
        clienteId: pedido.clienteId,
        // Un nombre nuevo en cada subida: una foto ya subida no se reemplaza.
        nombre: nuevaClaveIdempotencia(),
        foto: foto,
      );
      await repositorio.enviar(
        pedidoId: pedido.id,
        montoCentimos: montoEnCentimos(_monto.text)!,
        metodo: _metodo,
        imagenRuta: ruta,
        numeroOperacion: _operacion.text,
      );
      ref.invalidate(comprobantesDePedidoProvider(pedido.id));
      if (mounted) Navigator.of(context).pop(true);
    } catch (e, st) {
      developer.log(
        'No se pudo enviar el comprobante.',
        name: 'comprobantes',
        error: e,
        stackTrace: st,
      );
      // El pedido cambió (ya se pagó, se canceló o ya hay otro aviso): el
      // detalle se vuelve a leer para mostrarlo como está.
      if (esPedidoQueCambio(e)) ref.invalidate(pedidoPorIdProvider(pedido.id));
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _error = mensajeDeEnvio(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final pedido = widget.pedido;
    final error = _error;
    return Scaffold(
      backgroundColor: ColoresApp.fondoPantalla,
      appBar: AppBar(
        backgroundColor: ColoresApp.fondoPantalla,
        title: const Text('Ya pagué'),
      ),
      body: SafeArea(
        child: Form(
          key: _formulario,
          // Todo el formulario se construye siempre (no una lista perezosa):
          // así se validan también los campos que no están a la vista.
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Pedido #${pedido.numero} · falta pagar '
                  '${pedido.saldoPendienteCentimos.formatoSoles}',
                  style: textos.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Envía la foto del comprobante de tu Yape, Plin o '
                  'transferencia. Tu distribuidor revisará que el pago llegó y '
                  'lo confirmará.',
                  style: textos.bodyMedium?.copyWith(
                    color: ColoresApp.textoSuave,
                  ),
                ),
                const SizedBox(height: 16),
                _CampoFoto(
                  foto: _foto,
                  ocupado: _eligiendo || _enviando,
                  error: _errorFoto,
                  alElegir: _elegirFoto,
                ),
                const SizedBox(height: 16),
                CampoEtiquetado(
                  etiqueta: 'Monto que pagaste (S/)',
                  controller: _monto,
                  soloLectura: _enviando,
                  teclado: const TextInputType.numberWithOptions(decimal: true),
                  validator: (texto) => errorDeMonto(
                    texto ?? '',
                    saldoCentimos: pedido.saldoPendienteCentimos,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  '¿Cómo pagaste?',
                  style: textos.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final metodo in metodosConComprobante)
                      ChoiceChip(
                        label: Text(nombreMetodo(metodo)),
                        selected: _metodo == metodo,
                        onSelected: _enviando
                            ? null
                            : (_) => setState(() => _metodo = metodo),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                CampoEtiquetado(
                  etiqueta: 'N.º de operación (opcional)',
                  controller: _operacion,
                  soloLectura: _enviando,
                  pista: 'El que aparece en tu comprobante',
                  largoMaximo: maxNumeroOperacion,
                  accion: TextInputAction.done,
                ),
                if (error != null) ...[
                  const SizedBox(height: 16),
                  Semantics(
                    liveRegion: true,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: ColoresApp.fondoError,
                        borderRadius: BorderRadius.circular(radioApp),
                      ),
                      child: Text(
                        error,
                        style: textos.bodyMedium?.copyWith(
                          color: ColoresApp.error,
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _enviando ? null : _enviar,
                  child: _enviando
                      ? const SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                      : const Text('Enviar comprobante'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// La foto del comprobante: un recuadro para agregarla o, ya elegida, su
/// vista previa con "Cambiar foto".
class _CampoFoto extends StatelessWidget {
  const _CampoFoto({
    required this.foto,
    required this.ocupado,
    required this.error,
    required this.alElegir,
  });

  final FotoComprobante? foto;
  final bool ocupado;
  final String? error;
  final VoidCallback alElegir;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final foto = this.foto;
    final error = this.error;
    final borde = Border.all(
      color: error == null ? ColoresApp.borde : ColoresApp.error,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Foto del comprobante',
          style: textos.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        if (foto == null)
          Material(
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radioApp),
              side: borde.top,
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: ocupado ? null : alElegir,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 28,
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.add_a_photo_outlined,
                      size: 32,
                      color: ColoresApp.azul,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Agregar foto',
                      style: textos.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: ColoresApp.azul,
                      ),
                    ),
                    Text(
                      'Tómale una foto o elige la captura de tu galería.',
                      textAlign: TextAlign.center,
                      style: textos.bodyMedium?.copyWith(
                        color: ColoresApp.textoSuave,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        else ...[
          Container(
            height: 240,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: ColoresApp.fondoSoloLectura,
              border: borde,
              borderRadius: BorderRadius.circular(radioApp),
            ),
            child: Image.memory(
              foto.bytes,
              fit: BoxFit.contain,
              semanticLabel: 'Foto del comprobante elegida',
              errorBuilder: (_, _, _) => const Center(
                child: Icon(
                  Icons.image_outlined,
                  size: 40,
                  color: ColoresApp.textoSuave,
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: ocupado ? null : alElegir,
              icon: const Icon(Icons.autorenew_rounded),
              label: const Text('Cambiar foto'),
            ),
          ),
        ],
        if (error != null) ...[
          const SizedBox(height: 6),
          Semantics(
            liveRegion: true,
            child: Text(
              error,
              style: textos.bodyMedium?.copyWith(color: ColoresApp.error),
            ),
          ),
        ],
      ],
    );
  }
}
