import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/tema_panel.dart';
import '../../../shared/widgets/estados.dart';
import '../../../shared/widgets/tarjeta_seccion.dart';
import '../../sesion/presentation/control_acceso.dart';
import '../domain/configuracion_repositorio.dart';
import '../domain/validaciones.dart';
import 'configuracion_providers.dart';
import 'vista_previa_app.dart';
import 'vista_previa_panel.dart';

/// Texto del interruptor que elige entre una marca para todo o una para el
/// panel y otra para la app.
const textoMarcaUnica = 'Usar la misma marca en tu panel y en la app';

/// Nombre comercial, logo y colores del panel y de la app de los clientes,
/// con una vista previa de cada uno. La marca puede ser la misma para los
/// dos o una distinta para cada uno.
class PestanaMarca extends ConsumerStatefulWidget {
  const PestanaMarca({super.key});

  @override
  ConsumerState<PestanaMarca> createState() => _PestanaMarcaState();
}

/// Logo y colores de una marca mientras se editan.
class _Edicion {
  _Edicion(String primario, String secundario)
    : primario = TextEditingController(text: _mostrar(primario)),
      secundario = TextEditingController(text: _mostrar(secundario));

  final TextEditingController primario;
  final TextEditingController secundario;
  CambioImagen logo = const MantenerImagen();
  String? errorLogo;

  static String _mostrar(String color) => normalizarColor(color) ?? color;

  void escuchar(VoidCallback alCambiar) {
    primario.addListener(alCambiar);
    secundario.addListener(alCambiar);
  }

  /// Vuelve a una marca guardada.
  void poner(String colorPrimario, String colorSecundario) {
    primario.text = _mostrar(colorPrimario);
    secundario.text = _mostrar(colorSecundario);
    logo = const MantenerImagen();
    errorLogo = null;
  }

  /// Copia lo que se está editando en otra marca.
  void copiarDe(_Edicion otra) {
    primario.text = otra.primario.text;
    secundario.text = otra.secundario.text;
    logo = otra.logo;
    errorLogo = null;
  }

  bool cambioFrente(String colorPrimario, String colorSecundario) =>
      normalizarColor(primario.text) != normalizarColor(colorPrimario) ||
      normalizarColor(secundario.text) != normalizarColor(colorSecundario) ||
      logo is! MantenerImagen;

  void dispose() {
    primario.dispose();
    secundario.dispose();
  }
}

class _PestanaMarcaState extends ConsumerState<PestanaMarca>
    with AutomaticKeepAliveClientMixin {
  // Conserva lo elegido al pasar a otra pestaña y volver.
  @override
  bool get wantKeepAlive => true;

  final _formulario = GlobalKey<FormState>();
  late final TextEditingController _nombre;

  /// La marca general (y la del panel si están separadas).
  late final _Edicion _panel;

  /// La marca de la app cuando está separada de la del panel.
  late final _Edicion _app;

  /// Una sola marca para el panel y la app.
  late bool _unica;
  bool _revisar = false;
  bool _guardando = false;
  String? _error;

  ConfigTema get _guardado =>
      ref.read(membresiaActivaProvider)?.distribuidor?.configTema ??
      const ConfigTema();

  @override
  void initState() {
    super.initState();
    final tema = _guardado;
    final app = tema.marcaDeLaApp;
    _nombre = TextEditingController(text: tema.nombre)..addListener(_alCambiar);
    _panel = _Edicion(tema.colorPrimario, tema.colorSecundario)
      ..escuchar(_alCambiar);
    _app = _Edicion(app.colorPrimario, app.colorSecundario)
      ..escuchar(_alCambiar);
    _unica = !tema.esIndividual;
  }

  @override
  void dispose() {
    _nombre.dispose();
    _panel.dispose();
    _app.dispose();
    super.dispose();
  }

  void _alCambiar() => setState(() {});

  bool _hayCambios(ConfigTema tema) {
    final app = tema.marcaDeLaApp;
    return _nombre.text.trim() != tema.nombre ||
        _panel.cambioFrente(tema.colorPrimario, tema.colorSecundario) ||
        _unica == tema.esIndividual ||
        (!_unica && _app.cambioFrente(app.colorPrimario, app.colorSecundario));
  }

  void _descartar(ConfigTema tema) {
    final app = tema.marcaDeLaApp;
    _nombre.text = tema.nombre;
    _panel.poner(tema.colorPrimario, tema.colorSecundario);
    _app.poner(app.colorPrimario, app.colorSecundario);
    setState(() {
      _unica = !tema.esIndividual;
      _revisar = false;
      _error = null;
    });
  }

  void _alternar(bool unica, ConfigTema tema) {
    setState(() {
      // Al separarlas por primera vez, la app empieza con lo que se está
      // eligiendo para todo.
      if (!unica && !tema.esIndividual) _app.copiarDe(_panel);
      _unica = unica;
    });
  }

  Future<void> _elegirLogo(_Edicion edicion) async {
    try {
      final imagen = await ref.read(selectorImagenProvider).elegir();
      if (imagen == null || !mounted) return;
      if (validarOriginal(imagen.bytes, que: 'El logo') case final motivo?) {
        setState(() => edicion.errorLogo = motivo);
        return;
      }
      final ajustado = await ref
          .read(ajustadorImagenProvider)
          .ajustar(context, imagen.bytes, titulo: 'Ajusta el logo');
      if (ajustado == null || !mounted) return;
      final motivo = validarLogo(ajustado);
      setState(() {
        edicion.errorLogo = motivo;
        if (motivo == null) edicion.logo = NuevaImagen(ajustado);
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => edicion.errorLogo =
              'No pudimos leer la imagen. Prueba con otra o inténtalo de '
              'nuevo.',
        );
      }
    }
  }

  /// Quitar un logo recién elegido vuelve al guardado; si no, lo quita.
  void _quitarLogo(_Edicion edicion, String? guardado) => setState(() {
    edicion.errorLogo = null;
    edicion.logo = edicion.logo is NuevaImagen && guardado == null
        ? const MantenerImagen()
        : const QuitarImagen();
  });

  Future<void> _guardar() async {
    setState(() => _revisar = true);
    if (!(_formulario.currentState?.validate() ?? false)) return;
    final unica = _unica;
    final avisos = ScaffoldMessenger.maybeOf(context);
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      await ref
          .read(accionesConfiguracionProvider)
          .guardarMarca(
            nombreComercial: _nombre.text,
            colorPrimario: normalizarColor(_panel.primario.text)!,
            colorSecundario: normalizarColor(_panel.secundario.text)!,
            logo: _panel.logo,
            app: unica
                ? null
                : DatosMarcaApp(
                    colorPrimario: normalizarColor(_app.primario.text)!,
                    colorSecundario: normalizarColor(_app.secundario.text)!,
                    logo: _app.logo,
                  ),
          );
      if (!mounted) return;
      final tema = _guardado;
      final app = tema.marcaDeLaApp;
      _nombre.text = _nombre.text.trim();
      _panel.poner(tema.colorPrimario, tema.colorSecundario);
      _app.poner(app.colorPrimario, app.colorSecundario);
      setState(() => _revisar = false);
      avisos?.showSnackBar(
        SnackBar(
          content: Text(
            unica
                ? 'Guardamos tu marca. Ya se ve en tu panel y tus clientes la '
                      'verán en la app.'
                : 'Guardamos tus marcas. Ya se ve la de tu panel y tus '
                      'clientes verán la suya en la app.',
          ),
        ),
      );
    } catch (e) {
      if (mounted) setState(() => _error = mensajeDeConfiguracion(e));
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  /// Logo que se ve en la vista previa: el recién elegido, ninguno o el
  /// guardado.
  Widget? _logoDe(_Edicion edicion, String? guardado) => switch (edicion.logo) {
    NuevaImagen(:final bytes) => Image.memory(bytes, fit: BoxFit.contain),
    QuitarImagen() => null,
    MantenerImagen() => switch (guardado) {
      final url? => Image.network(
        url,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => const Icon(
          Icons.broken_image_outlined,
          color: ColoresPanel.neutro500,
        ),
      ),
      null => null,
    },
  };

  /// Color de la vista previa: el escrito si es válido; si no, el guardado.
  static String _colorVisto(TextEditingController campo, String guardado) =>
      normalizarColor(campo.text) ?? normalizarColor(guardado) ?? guardado;

  Widget _bloque({
    required _Edicion edicion,
    required String? logoGuardado,
    required Widget? logo,
    required String sufijo,
    required String ayudaPrincipal,
    required String ayudaSecundario,
    required bool avisarContraste,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Logo',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: ColoresPanel.neutro900,
          ),
        ),
        const SizedBox(height: 2),
        const Text(
          'PNG, JPG o WebP. Luego lo ajustas al cuadro; se ve mejor con fondo '
          'blanco.',
          style: TextStyle(fontSize: 13, color: ColoresPanel.neutro500),
        ),
        const SizedBox(height: 12),
        _Logo(
          logo: logo,
          deshabilitado: _guardando,
          error: edicion.errorLogo,
          alElegir: () => _elegirLogo(edicion),
          alQuitar: logo == null
              ? null
              : () => _quitarLogo(edicion, logoGuardado),
        ),
        const SizedBox(height: 24),
        _SelectorColor(
          etiqueta: 'Color principal',
          etiquetaCampo: 'Código del color principal$sufijo',
          ayuda: ayudaPrincipal,
          controller: edicion.primario,
          deshabilitado: _guardando,
          avisarContraste: avisarContraste,
        ),
        const SizedBox(height: 24),
        _SelectorColor(
          etiqueta: 'Color secundario',
          etiquetaCampo: 'Código del color secundario$sufijo',
          ayuda: ayudaSecundario,
          controller: edicion.secundario,
          deshabilitado: _guardando,
          avisarContraste: false,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final distribuidor = ref.watch(
      membresiaActivaProvider.select((m) => m?.distribuidor),
    );
    if (distribuidor == null) return const EstadoCarga();
    final tema = distribuidor.configTema;
    final appGuardada = tema.marcaDeLaApp;
    final cambios = _hayCambios(tema);
    final error = _error;
    final nombreVisible = _nombre.text.trim().isEmpty
        ? distribuidor.nombre
        : _nombre.text.trim();

    final logoPanel = _logoDe(_panel, tema.logoUrl);
    final logoApp = _unica ? logoPanel : _logoDe(_app, appGuardada.logoUrl);
    final vistaPanel = VistaPreviaPanel(
      nombre: nombreVisible,
      logo: logoPanel,
      colorPrimario: _colorVisto(_panel.primario, tema.colorPrimario),
      colorSecundario: _colorVisto(_panel.secundario, tema.colorSecundario),
    );
    final (primarioApp, secundarioApp) = _unica
        ? (
            _colorVisto(_panel.primario, tema.colorPrimario),
            _colorVisto(_panel.secundario, tema.colorSecundario),
          )
        : (
            _colorVisto(_app.primario, appGuardada.colorPrimario),
            _colorVisto(_app.secundario, appGuardada.colorSecundario),
          );
    final vistaApp = VistaPreviaApp(
      nombre: nombreVisible,
      logo: logoApp,
      colorPrimario: Color(argbDe(primarioApp) ?? 0xFF1F3A5F),
      colorSecundario: Color(argbDe(secundarioApp) ?? 0xFFF2A900),
    );

    final marcas = _unica
        ? [
            TarjetaSeccion(
              key: const ValueKey('seccion Logo'),
              titulo: 'Logo',
              descripcion:
                  'PNG, JPG o WebP. Luego lo ajustas al cuadro; se ve mejor '
                  'con fondo blanco.',
              child: _Logo(
                logo: logoPanel,
                deshabilitado: _guardando,
                error: _panel.errorLogo,
                alElegir: () => _elegirLogo(_panel),
                alQuitar: logoPanel == null
                    ? null
                    : () => _quitarLogo(_panel, tema.logoUrl),
              ),
            ),
            const SizedBox(height: 16),
            TarjetaSeccion(
              key: const ValueKey('seccion Colores'),
              titulo: 'Colores',
              descripcion: 'Elige uno de la lista o escribe su código.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SelectorColor(
                    etiqueta: 'Color principal',
                    etiquetaCampo: 'Código del color principal',
                    ayuda:
                        'Menú, botones y enlaces de tu panel; barra superior '
                        'y botones de la app.',
                    controller: _panel.primario,
                    deshabilitado: _guardando,
                    avisarContraste: true,
                  ),
                  const SizedBox(height: 24),
                  _SelectorColor(
                    etiqueta: 'Color secundario',
                    etiquetaCampo: 'Código del color secundario',
                    ayuda:
                        'Detalles que destacan en tu panel y ofertas en la '
                        'app.',
                    controller: _panel.secundario,
                    deshabilitado: _guardando,
                    avisarContraste: false,
                  ),
                ],
              ),
            ),
          ]
        : [
            TarjetaSeccion(
              key: const ValueKey('seccion Tu panel'),
              titulo: 'Tu panel',
              descripcion: 'Lo que ves tú y tu equipo.',
              child: _bloque(
                edicion: _panel,
                logoGuardado: tema.logoUrl,
                logo: logoPanel,
                sufijo: ' del panel',
                ayudaPrincipal: 'Menú, botones y enlaces.',
                ayudaSecundario: 'Detalles que destacan.',
                // El panel ajusta solo el texto para que se lea.
                avisarContraste: false,
              ),
            ),
            const SizedBox(height: 16),
            TarjetaSeccion(
              key: const ValueKey('seccion App de tus clientes'),
              titulo: 'App de tus clientes',
              descripcion: 'Lo que ven tus clientes al hacer sus pedidos.',
              child: _bloque(
                edicion: _app,
                logoGuardado: appGuardada.logoUrl,
                logo: logoApp,
                sufijo: ' de la app',
                ayudaPrincipal: 'Barra superior y botones.',
                ayudaSecundario: 'Ofertas y detalles que destacan.',
                avisarContraste: true,
              ),
            ),
          ];

    final formulario = Form(
      key: _formulario,
      autovalidateMode: _revisar
          ? AutovalidateMode.onUserInteraction
          : AutovalidateMode.disabled,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TarjetaSeccion(
            titulo: 'Nombre comercial',
            descripcion:
                'Es el nombre que ven tus clientes en la app y el que sale en '
                'tu menú.',
            child: TextFormField(
              controller: _nombre,
              enabled: !_guardando,
              textCapitalization: TextCapitalization.words,
              maxLength: largoMaximoNombre,
              decoration: InputDecoration(
                labelText: 'Nombre comercial (opcional)',
                hintText: distribuidor.nombre,
                helperText:
                    'Si lo dejas vacío, usamos "${distribuidor.nombre}".',
                counterText: '',
              ),
              validator: (v) => (v ?? '').trim().isEmpty
                  ? null
                  : validarNombre(v ?? '', que: 'el nombre comercial'),
            ),
          ),
          const SizedBox(height: 16),
          TarjetaSeccion(
            titulo: 'Dónde se usa',
            descripcion:
                'Tu panel y la app de tus clientes pueden llevar la '
                'misma marca o una cada uno.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // La tarjeta pinta su fondo: el interruptor necesita un
                // Material propio para su efecto al tocar.
                Material(
                  type: MaterialType.transparency,
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(textoMarcaUnica),
                    subtitle: Text(
                      _unica
                          ? 'Un logo y unos colores para los dos.'
                          : 'Cada uno con su logo y sus colores.',
                    ),
                    value: _unica,
                    onChanged: _guardando ? null : (v) => _alternar(v, tema),
                  ),
                ),
                if (_unica && tema.esIndividual) ...[
                  const SizedBox(height: 8),
                  const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: ColoresPanel.aviso500,
                      ),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Al guardar, la app de tus clientes dejará su marca '
                          'propia y usará la de tu panel.',
                          style: TextStyle(
                            fontSize: 13,
                            color: ColoresPanel.neutro700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          ...marcas,
          if (error != null) ...[const SizedBox(height: 16), CajaError(error)],
          const SizedBox(height: 20),
          Row(
            children: [
              FilledButton(
                onPressed: cambios && !_guardando ? _guardar : null,
                child: _guardando
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Guardar cambios'),
              ),
              if (cambios && !_guardando) ...[
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () => _descartar(tema),
                  child: const Text('Descartar'),
                ),
              ],
            ],
          ),
        ],
      ),
    );

    Widget conTitulo(String titulo, Widget vista) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: ColoresPanel.neutro700,
          ),
        ),
        const SizedBox(height: 10),
        vista,
      ],
    );
    final vistas = [
      conTitulo('Tu panel', vistaPanel),
      conTitulo('App de tus clientes', vistaApp),
    ];

    return LayoutBuilder(
      builder: (context, limites) {
        const relleno = EdgeInsets.only(top: 20, bottom: 24);
        if (limites.maxWidth < 1000) {
          return SingleChildScrollView(
            padding: relleno,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                formulario,
                const SizedBox(height: 24),
                Wrap(spacing: 32, runSpacing: 24, children: vistas),
              ],
            ),
          );
        }
        // En pantallas anchas solo se desplaza el formulario: las vistas
        // previas quedan a la vista mientras se eligen colores más abajo.
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: SingleChildScrollView(
                  padding: relleno,
                  child: formulario,
                ),
              ),
            ),
            const SizedBox(width: 32),
            SingleChildScrollView(
              padding: relleno,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [vistas[0], const SizedBox(height: 24), vistas[1]],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo({
    required this.logo,
    required this.deshabilitado,
    required this.error,
    required this.alElegir,
    required this.alQuitar,
  });

  final Widget? logo;
  final bool deshabilitado;
  final String? error;
  final VoidCallback alElegir;
  final VoidCallback? alQuitar;

  @override
  Widget build(BuildContext context) {
    final logo = this.logo;
    final error = this.error;
    final alQuitar = this.alQuitar;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Semantics(
              label: logo == null ? 'Sin logo' : 'Logo actual',
              child: Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: ColoresPanel.neutro50,
                  border: Border.all(color: ColoresPanel.neutro200),
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.all(8),
                child:
                    logo ??
                    const Icon(
                      Icons.image_outlined,
                      size: 32,
                      color: ColoresPanel.neutro300,
                    ),
              ),
            ),
            const SizedBox(width: 20),
            Flexible(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: deshabilitado ? null : alElegir,
                    icon: const Icon(Icons.upload_rounded, size: 18),
                    label: Text(logo == null ? 'Subir logo' : 'Cambiar logo'),
                  ),
                  if (alQuitar != null)
                    TextButton(
                      onPressed: deshabilitado ? null : alQuitar,
                      child: const Text('Quitar logo'),
                    ),
                ],
              ),
            ),
          ],
        ),
        if (error != null) ...[
          const SizedBox(height: 12),
          Semantics(
            liveRegion: true,
            child: Text(
              error,
              style: const TextStyle(
                fontSize: 13,
                color: ColoresPanel.peligro500,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _SelectorColor extends StatelessWidget {
  const _SelectorColor({
    required this.etiqueta,
    required this.etiquetaCampo,
    required this.ayuda,
    required this.controller,
    required this.deshabilitado,
    required this.avisarContraste,
  });

  final String etiqueta;

  /// Etiqueta del campo del código, distinta en cada bloque.
  final String etiquetaCampo;
  final String ayuda;
  final TextEditingController controller;
  final bool deshabilitado;

  /// Avisa si el texto blanco no se lee bien sobre el color elegido.
  final bool avisarContraste;

  @override
  Widget build(BuildContext context) {
    final elegido = normalizarColor(controller.text);
    final argb = argbDe(controller.text);
    final poco = avisarContraste && argb != null && !textoBlancoLegible(argb);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          etiqueta,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: ColoresPanel.neutro900,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          ayuda,
          style: const TextStyle(fontSize: 13, color: ColoresPanel.neutro500),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (nombre, hex) in coloresSugeridos)
              _Muestra(
                nombre: nombre,
                color: Color(argbDe(hex)!),
                elegida: elegido == hex,
                alTocar: deshabilitado ? null : () => controller.text = hex,
              ),
          ],
        ),
        const SizedBox(height: 12),
        // Cabe la etiqueta más larga ("…secundario de la app") sin pasar
        // del ancho de un celular.
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: TextFormField(
            controller: controller,
            enabled: !deshabilitado,
            maxLength: 7,
            decoration: InputDecoration(
              labelText: etiquetaCampo,
              hintText: '#1F3A5F',
              counterText: '',
              prefixIcon: Padding(
                padding: const EdgeInsets.all(12),
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: argb == null ? null : Color(argb),
                    border: Border.all(color: ColoresPanel.neutro300),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ),
            validator: (v) => validarColor(v ?? ''),
          ),
        ),
        if (poco) ...[
          const SizedBox(height: 8),
          const Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                size: 18,
                color: ColoresPanel.aviso500,
              ),
              SizedBox(width: 6),
              Flexible(
                child: Text(
                  'El texto blanco no se lee bien sobre este color. Elige uno '
                  'más oscuro.',
                  style: TextStyle(fontSize: 13, color: ColoresPanel.neutro700),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Muestra extends StatelessWidget {
  const _Muestra({
    required this.nombre,
    required this.color,
    required this.elegida,
    required this.alTocar,
  });

  final String nombre;
  final Color color;
  final bool elegida;
  final VoidCallback? alTocar;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: nombre,
      child: Semantics(
        button: true,
        selected: elegida,
        label: nombre,
        excludeSemantics: true,
        child: InkWell(
          onTap: alTocar,
          customBorder: const CircleBorder(),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(
                color: elegida
                    ? ColoresPanel.neutro900
                    : ColoresPanel.neutro200,
                width: elegida ? 2.5 : 1,
              ),
            ),
            child: elegida
                ? Icon(
                    Icons.check_rounded,
                    size: 18,
                    color: Color(textoSobre(color.toARGB32())),
                  )
                : null,
          ),
        ),
      ),
    );
  }
}
