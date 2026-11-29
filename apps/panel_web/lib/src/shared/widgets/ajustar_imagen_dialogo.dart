import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../config/tema_panel.dart';

/// Cómo entra la imagen en el cuadro.
enum ModoAjuste {
  /// Llena el cuadro; lo que sobra se recorta.
  recortar,

  /// Se ve entera, centrada sobre fondo blanco.
  completa,
}

/// Lado, en píxeles, de la imagen cuadrada que se sube: nítida en la app y
/// liviana para el celular.
const ladoImagenFinal = 800;

/// Encuadra una imagen antes de subirla. Las pruebas lo reemplazan.
abstract interface class AjustadorImagen {
  /// PNG cuadrado listo para subir, o null si la persona canceló. Lanza si
  /// la imagen no se puede leer.
  Future<Uint8List?> ajustar(
    BuildContext context,
    Uint8List bytes, {
    String titulo,
  });
}

/// [AjustadorImagen] con [AjustarImagenDialogo].
class AjustadorConDialogo implements AjustadorImagen {
  const AjustadorConDialogo();

  @override
  Future<Uint8List?> ajustar(
    BuildContext context,
    Uint8List bytes, {
    String titulo = 'Ajusta la foto',
  }) => AjustarImagenDialogo.mostrar(context, bytes, titulo: titulo);
}

/// Ventana para encuadrar una imagen en un cuadrado antes de subirla:
/// arrastrar y acercar para elegir qué parte se ve, o mostrarla entera.
/// Devuelve un PNG cuadrado de [ladoImagenFinal] px, o null si se canceló.
class AjustarImagenDialogo extends StatefulWidget {
  const AjustarImagenDialogo({
    required this.imagen,
    this.titulo = 'Ajusta la foto',
    super.key,
  });

  final ui.Image imagen;
  final String titulo;

  /// Decodifica [bytes] y abre la ventana. Lanza si no es una imagen que el
  /// navegador pueda leer.
  static Future<Uint8List?> mostrar(
    BuildContext context,
    Uint8List bytes, {
    String titulo = 'Ajusta la foto',
  }) async {
    final imagen = await decodificarImagen(bytes);
    if (!context.mounted) {
      imagen.dispose();
      return null;
    }
    // La ventana se queda con la imagen y la libera al desaparecer (después
    // de su animación de cierre, no antes).
    return showDialog<Uint8List>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AjustarImagenDialogo(imagen: imagen, titulo: titulo),
    );
  }

  @override
  State<AjustarImagenDialogo> createState() => _AjustarImagenDialogoState();
}

/// Decodifica una imagen con el motor del navegador (rápido, sin bloquear).
Future<ui.Image> decodificarImagen(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  try {
    return (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
  }
}

/// Encuadre de la imagen dentro del cuadro de lado [lado] (en la vista).
class Encuadre {
  const Encuadre({
    required this.modo,
    required this.zoom,
    required this.desplazamiento,
  });

  static const inicial = Encuadre(
    modo: ModoAjuste.recortar,
    zoom: 1,
    desplazamiento: Offset.zero,
  );

  final ModoAjuste modo;

  /// 1 = la imagen justo cubre el cuadro; hasta 4.
  final double zoom;

  /// Posición de la esquina superior izquierda de la imagen respecto del
  /// cuadro, en píxeles de la vista. En `completa` no se usa.
  final Offset desplazamiento;
}

/// Escala de la imagen ([ancho] × [alto]) para un cuadro de [lado].
double escalaDe(Encuadre e, double ancho, double alto, double lado) =>
    e.modo == ModoAjuste.completa
    ? lado / math.max(ancho, alto)
    : lado / math.min(ancho, alto) * e.zoom;

/// Limita el desplazamiento para que, recortando, la imagen siempre cubra
/// el cuadro (sin bordes vacíos).
Offset limitar(
  Offset d,
  double ancho,
  double alto,
  double escala,
  double lado,
) {
  final minX = math.min(0.0, lado - ancho * escala);
  final minY = math.min(0.0, lado - alto * escala);
  return Offset(d.dx.clamp(minX, 0.0), d.dy.clamp(minY, 0.0));
}

/// Desplazamiento que centra la imagen en el cuadro.
Offset centrado(double ancho, double alto, double escala, double lado) =>
    Offset((lado - ancho * escala) / 2, (lado - alto * escala) / 2);

/// Dibuja el encuadre en un PNG cuadrado de [salida] px, con fondo blanco.
Future<Uint8List> exportarEncuadre(
  ui.Image imagen,
  Encuadre e, {
  required double lado,
  int salida = ladoImagenFinal,
}) async {
  final ancho = imagen.width.toDouble();
  final alto = imagen.height.toDouble();
  final escala = escalaDe(e, ancho, alto, lado);
  final factor = salida / lado;
  final destino = e.modo == ModoAjuste.completa
      ? centrado(ancho, alto, escala, lado)
      : limitar(e.desplazamiento, ancho, alto, escala, lado);

  final grabador = ui.PictureRecorder();
  ui.Canvas(grabador)
    ..drawRect(
      Rect.fromLTWH(0, 0, salida.toDouble(), salida.toDouble()),
      ui.Paint()..color = const Color(0xFFFFFFFF),
    )
    ..drawImageRect(
      imagen,
      Rect.fromLTWH(0, 0, ancho, alto),
      Rect.fromLTWH(
        destino.dx * factor,
        destino.dy * factor,
        ancho * escala * factor,
        alto * escala * factor,
      ),
      ui.Paint()..filterQuality = ui.FilterQuality.high,
    );
  final dibujo = grabador.endRecording();
  final resultado = await dibujo.toImage(salida, salida);
  dibujo.dispose();
  try {
    final datos = await resultado.toByteData(format: ui.ImageByteFormat.png);
    if (datos == null) throw StateError('No se pudo exportar la imagen.');
    return datos.buffer.asUint8List();
  } finally {
    resultado.dispose();
  }
}

class _AjustarImagenDialogoState extends State<AjustarImagenDialogo> {
  /// Lado del cuadro en pantalla.
  static const _lado = 320.0;

  late Encuadre _encuadre;
  bool _exportando = false;
  String? _error;

  double get _ancho => widget.imagen.width.toDouble();
  double get _alto => widget.imagen.height.toDouble();

  @override
  void initState() {
    super.initState();
    _encuadre = _conCentro(Encuadre.inicial);
  }

  @override
  void dispose() {
    widget.imagen.dispose();
    super.dispose();
  }

  /// El mismo encuadre con la imagen centrada.
  Encuadre _conCentro(Encuadre e) => Encuadre(
    modo: e.modo,
    zoom: e.zoom,
    desplazamiento: centrado(
      _ancho,
      _alto,
      escalaDe(e, _ancho, _alto, _lado),
      _lado,
    ),
  );

  void _mover(Offset delta) {
    if (_encuadre.modo == ModoAjuste.completa) return;
    final escala = escalaDe(_encuadre, _ancho, _alto, _lado);
    setState(() {
      _encuadre = Encuadre(
        modo: _encuadre.modo,
        zoom: _encuadre.zoom,
        desplazamiento: limitar(
          _encuadre.desplazamiento + delta,
          _ancho,
          _alto,
          escala,
          _lado,
        ),
      );
    });
  }

  /// Cambia el acercamiento sin mover lo que está en el centro del cuadro.
  void _acercar(double zoom) {
    final antes = escalaDe(_encuadre, _ancho, _alto, _lado);
    final despues = Encuadre(
      modo: _encuadre.modo,
      zoom: zoom,
      desplazamiento: _encuadre.desplazamiento,
    );
    final escala = escalaDe(despues, _ancho, _alto, _lado);
    // Punto de la imagen que está en el centro del cuadro.
    final centro =
        (const Offset(_lado / 2, _lado / 2) - _encuadre.desplazamiento) / antes;
    setState(() {
      _encuadre = Encuadre(
        modo: despues.modo,
        zoom: zoom,
        desplazamiento: limitar(
          const Offset(_lado / 2, _lado / 2) - centro * escala,
          _ancho,
          _alto,
          escala,
          _lado,
        ),
      );
    });
  }

  void _cambiarModo(ModoAjuste modo) => setState(
    () => _encuadre = _conCentro(
      Encuadre(modo: modo, zoom: 1, desplazamiento: Offset.zero),
    ),
  );

  Future<void> _usar() async {
    setState(() {
      _exportando = true;
      _error = null;
    });
    try {
      final bytes = await exportarEncuadre(
        widget.imagen,
        _encuadre,
        lado: _lado,
      );
      if (mounted) Navigator.of(context).pop(bytes);
    } catch (_) {
      if (mounted) {
        setState(() {
          _exportando = false;
          _error = 'No pudimos preparar la imagen. Prueba con otra.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final escala = escalaDe(_encuadre, _ancho, _alto, _lado);
    final recortando = _encuadre.modo == ModoAjuste.recortar;
    final posicion = recortando
        ? _encuadre.desplazamiento
        : centrado(_ancho, _alto, escala, _lado);
    final error = _error;

    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.titulo,
                style: tema.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                recortando
                    ? 'Arrastra la foto y acércala para elegir qué parte se '
                          've en el cuadro.'
                    : 'La foto se ve entera, sobre fondo blanco.',
                style: const TextStyle(color: ColoresPanel.neutro500),
              ),
              const SizedBox(height: 16),
              Center(
                child: Semantics(
                  label: 'Vista previa del encuadre',
                  child: GestureDetector(
                    onPanUpdate: (d) => _mover(d.delta),
                    child: MouseRegion(
                      cursor: recortando
                          ? SystemMouseCursors.grab
                          : SystemMouseCursors.basic,
                      child: Container(
                        width: _lado,
                        height: _lado,
                        decoration: BoxDecoration(
                          color: ColoresPanel.blanco,
                          border: Border.all(color: ColoresPanel.neutro300),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          children: [
                            Positioned(
                              left: posicion.dx,
                              top: posicion.dy,
                              width: _ancho * escala,
                              height: _alto * escala,
                              child: RawImage(
                                image: widget.imagen,
                                fit: BoxFit.fill,
                                filterQuality: FilterQuality.medium,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SegmentedButton<ModoAjuste>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: ModoAjuste.recortar,
                    icon: Icon(Icons.crop_rounded, size: 18),
                    label: Text('Recortar'),
                  ),
                  ButtonSegment(
                    value: ModoAjuste.completa,
                    icon: Icon(Icons.fit_screen_outlined, size: 18),
                    label: Text('Completa'),
                  ),
                ],
                selected: {_encuadre.modo},
                onSelectionChanged: _exportando
                    ? null
                    : (s) => _cambiarModo(s.first),
              ),
              if (recortando) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.zoom_out_rounded,
                      color: ColoresPanel.neutro500,
                    ),
                    Expanded(
                      child: Slider(
                        value: _encuadre.zoom,
                        min: 1,
                        max: 4,
                        label: 'Acercar',
                        semanticFormatterCallback: (v) =>
                            'Acercamiento ${v.toStringAsFixed(1)} veces',
                        onChanged: _exportando ? null : _acercar,
                      ),
                    ),
                    const Icon(
                      Icons.zoom_in_rounded,
                      color: ColoresPanel.neutro500,
                    ),
                  ],
                ),
                Align(
                  child: TextButton.icon(
                    onPressed: _exportando
                        ? null
                        : () => setState(
                            () => _encuadre = _conCentro(Encuadre.inicial),
                          ),
                    icon: const Icon(Icons.center_focus_strong_outlined),
                    label: const Text('Centrar'),
                  ),
                ),
              ],
              if (error != null) ...[
                const SizedBox(height: 8),
                Text(
                  error,
                  style: const TextStyle(color: ColoresPanel.peligro500),
                ),
              ],
              const SizedBox(height: 12),
              // Si no caben en una fila (letra grande), se apilan.
              OverflowBar(
                alignment: MainAxisAlignment.end,
                spacing: 8,
                overflowSpacing: 8,
                overflowAlignment: OverflowBarAlignment.end,
                children: [
                  TextButton(
                    onPressed: _exportando
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: const Text('Cancelar'),
                  ),
                  FilledButton(
                    onPressed: _exportando ? null : _usar,
                    child: _exportando
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Usar esta foto'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
