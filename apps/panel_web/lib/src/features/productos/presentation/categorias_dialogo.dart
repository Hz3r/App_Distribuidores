import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/tema_panel.dart';
import '../../../shared/formato.dart';
import '../../../shared/imagenes.dart';
import '../../../shared/widgets/estados.dart';
import '../../configuracion/presentation/configuracion_providers.dart';
import '../domain/catalogo_repositorio.dart';
import 'catalogo_providers.dart';

/// Una categoría mientras se edita. [id] nulo = nueva, aún sin guardar.
class _Fila {
  _Fila({this.original, required String nombre, required this.activo})
    : nombre = TextEditingController(text: nombre);

  final Categoria? original;
  final TextEditingController nombre;
  bool activo;

  /// Qué hacer con su foto al guardar.
  CambioImagen foto = const MantenerImagen();

  String? get id => original?.id;
}

/// Administra las categorías: orden (el que ven los clientes en la app),
/// nombre, foto, visibilidad y categorías nuevas. Los cambios se aplican al
/// guardar. Solo para el admin.
class CategoriasDialogo extends ConsumerStatefulWidget {
  const CategoriasDialogo({super.key});

  /// Abre el diálogo. Devuelve `true` si se guardó algo.
  static Future<bool?> mostrar(BuildContext context) async {
    final avisos = ScaffoldMessenger.maybeOf(context);
    final guardado = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const CategoriasDialogo(),
    );
    if (guardado == true) {
      avisos?.showSnackBar(
        const SnackBar(content: Text('Guardamos las categorías.')),
      );
    }
    return guardado;
  }

  @override
  ConsumerState<CategoriasDialogo> createState() => _CategoriasDialogoState();
}

class _CategoriasDialogoState extends ConsumerState<CategoriasDialogo> {
  final _nueva = TextEditingController();
  List<_Fila>? _filas;
  bool _guardando = false;
  String? _error;
  String? _errorNueva;

  @override
  void dispose() {
    _nueva.dispose();
    for (final fila in _filas ?? const <_Fila>[]) {
      fila.nombre.dispose();
    }
    super.dispose();
  }

  /// La primera vez que llegan las categorías, arma las filas editables.
  void _cargar(List<Categoria> categorias) {
    if (_filas != null) return;
    _filas = [
      for (final c in categorias)
        _Fila(original: c, nombre: c.nombre, activo: c.activo)
          ..nombre.addListener(_alCambiar),
    ];
  }

  void _alCambiar() => setState(() {});

  /// `true` si la persona movió alguna categoría. Se compara la secuencia,
  /// no los números de `orden`: pueden empezar en 1 o tener saltos.
  bool _reordenado(List<_Fila> filas) {
    final existentes = [for (final f in filas) ?f.original];
    final originales = [...existentes]
      ..sort((a, b) {
        final porOrden = a.orden.compareTo(b.orden);
        return porOrden != 0 ? porOrden : a.nombre.compareTo(b.nombre);
      });
    for (var i = 0; i < existentes.length; i++) {
      if (existentes[i].id != originales[i].id) return true;
    }
    // Una nueva movida antes de alguna existente también cambia el orden.
    final primeraNueva = filas.indexWhere((f) => f.original == null);
    return primeraNueva >= 0 &&
        filas.skip(primeraNueva).any((f) => f.original != null);
  }

  bool _hayCambios(List<_Fila> filas) =>
      _reordenado(filas) ||
      filas.any(
        (f) =>
            f.original == null ||
            f.nombre.text.trim() != f.original!.nombre ||
            f.activo != f.original!.activo ||
            f.foto is! MantenerImagen,
      );

  /// Elige la foto de [fila] y la encuadra en un cuadrado, igual que la de
  /// un producto: así se ve bien en el recuadro de la app.
  Future<void> _elegirFoto(_Fila fila) async {
    try {
      final imagen = await ref.read(selectorImagenProvider).elegir();
      if (imagen == null || !mounted) return;
      if (validarOriginal(imagen.bytes, que: 'La foto') case final motivo?) {
        setState(() => _error = motivo);
        return;
      }
      final ajustada = await ref
          .read(ajustadorImagenProvider)
          .ajustar(context, imagen.bytes, titulo: 'Ajusta la foto');
      if (ajustada == null || !mounted) return;
      final motivo = validarImagen(ajustada, que: 'La foto');
      setState(() {
        _error = motivo;
        if (motivo == null) fila.foto = NuevaImagen(ajustada);
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'No pudimos leer la imagen. Prueba con otra o inténtalo de '
              'nuevo.',
        );
      }
    }
  }

  void _quitarFoto(_Fila fila) => setState(() {
    _error = null;
    // Sin foto guardada, quitar la recién elegida es volver a como estaba.
    fila.foto = fila.original?.imagenUrl == null
        ? const MantenerImagen()
        : const QuitarImagen();
  });

  /// La foto de [fila] como se verá al guardar, o null si queda sin foto.
  Widget? _vistaFoto(_Fila fila) => switch (fila.foto) {
    NuevaImagen(:final bytes) => Image.memory(bytes, fit: BoxFit.cover),
    QuitarImagen() => null,
    MantenerImagen() => switch (fila.original?.imagenUrl) {
      final url? => Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const Icon(
          Icons.broken_image_outlined,
          color: ColoresPanel.neutro500,
        ),
      ),
      null => null,
    },
  };

  void _mover(int desde, int hasta) {
    final filas = _filas!;
    setState(() {
      final fila = filas.removeAt(desde);
      filas.insert(hasta, fila);
    });
  }

  String? _nombreInvalido(String nombre, {_Fila? excepto}) {
    final limpio = nombre.trim();
    if (limpio.isEmpty) return 'Escribe un nombre.';
    final buscado = normalizarBusqueda(limpio);
    final repetido = _filas!.any(
      (f) => f != excepto && normalizarBusqueda(f.nombre.text) == buscado,
    );
    return repetido ? 'Ya tienes una categoría con ese nombre.' : null;
  }

  void _agregar() {
    final motivo = _nombreInvalido(_nueva.text);
    if (motivo != null) {
      setState(() => _errorNueva = motivo);
      return;
    }
    setState(() {
      _filas!.add(
        _Fila(nombre: _nueva.text.trim(), activo: true)
          ..nombre.addListener(_alCambiar),
      );
      _nueva.clear();
      _errorNueva = null;
    });
  }

  Future<void> _guardar() async {
    final filas = _filas!;
    for (final fila in filas) {
      if (_nombreInvalido(fila.nombre.text, excepto: fila) case final m?) {
        setState(() => _error = 'Revisa los nombres: $m');
        return;
      }
    }
    setState(() {
      _guardando = true;
      _error = null;
    });
    // Si nadie movió nada, se conservan los números de `orden` y las
    // nuevas van al final; si se movió algo, cada una toma su posición.
    final reordenado = _reordenado(filas);
    var siguiente = filas.fold<int>(
      -1,
      (mayor, f) =>
          (f.original?.orden ?? -1) > mayor ? f.original!.orden : mayor,
    );
    final cambios = <CambioCategoria>[];
    final nuevas = <NuevaCategoria>[];
    for (final (i, fila) in filas.indexed) {
      final original = fila.original;
      final nombre = fila.nombre.text.trim();
      if (original == null) {
        nuevas.add(
          NuevaCategoria(
            nombre,
            reordenado ? i : ++siguiente,
            foto: switch (fila.foto) {
              NuevaImagen(:final bytes) => bytes,
              MantenerImagen() || QuitarImagen() => null,
            },
          ),
        );
        continue;
      }
      cambios.add(
        CambioCategoria(
          original.id,
          nombre: nombre == original.nombre ? null : nombre,
          orden: !reordenado || original.orden == i ? null : i,
          activo: fila.activo == original.activo ? null : fila.activo,
          foto: fila.foto,
        ),
      );
    }
    try {
      await ref
          .read(accionesCatalogoProvider)
          .guardarCategorias(cambios, nuevas: nuevas);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _guardando = false;
          _error = mensajeDe(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final consulta = ref.watch(categoriasProvider);
    final productos = ref.watch(productosProvider).value ?? const <Producto>[];
    if (consulta.value case final categorias?) _cargar(categorias);
    final filas = _filas;
    final error = _error;

    /// Productos que los clientes ven hoy en cada categoría.
    int visibles(String? id) =>
        productos.where((p) => p.categoriaId == id && p.activo).length;

    final Widget lista;
    if (filas == null) {
      lista = SizedBox(
        height: 160,
        child: consulta.hasError
            ? EstadoAviso.error(
                alReintentar: () => ref.invalidate(categoriasProvider),
              )
            : const EstadoCarga(),
      );
    } else if (filas.isEmpty) {
      lista = const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Text(
          'Aún no tienes categorías. Agrega la primera abajo.',
          textAlign: TextAlign.center,
          style: TextStyle(color: ColoresPanel.neutro500),
        ),
      );
    } else {
      lista = SizedBox(
        child: ReorderableListView.builder(
          shrinkWrap: true,
          buildDefaultDragHandles: false,
          itemCount: filas.length,
          onReorderItem: _mover,
          itemBuilder: (context, i) {
            final fila = filas[i];
            final cuantos = visibles(fila.id);
            final seOcultan = !fila.activo && (fila.original?.activo ?? true);
            return Padding(
              key: ObjectKey(fila),
              padding: const EdgeInsets.only(bottom: 8),
              child: _FilaCategoria(
                indice: i,
                total: filas.length,
                fila: fila,
                foto: _vistaFoto(fila),
                alElegirFoto: () => _elegirFoto(fila),
                alQuitarFoto: () => _quitarFoto(fila),
                productos: cuantos,
                aviso: seOcultan && cuantos > 0
                    ? cuantos == 1
                          ? 'Tus clientes dejarán de ver 1 producto.'
                          : 'Tus clientes dejarán de ver $cuantos productos.'
                    : null,
                deshabilitado: _guardando,
                alSubir: i == 0 ? null : () => _mover(i, i - 1),
                alBajar: i == filas.length - 1 ? null : () => _mover(i, i + 1),
                alCambiarVisible: (v) => setState(() => fila.activo = v),
              ),
            );
          },
        ),
      );
    }

    // En celular la ventana usa casi toda la pantalla y sus botones quedan
    // siempre a la vista: solo se desplaza la lista.
    final angosto = MediaQuery.sizeOf(context).width < 600;
    final margen = angosto ? 16.0 : 24.0;

    return Dialog(
      insetPadding: EdgeInsets.all(angosto ? 12 : 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(margen, 12, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Categorías',
                      style: tema.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cerrar sin guardar',
                    onPressed: _guardando
                        ? null
                        : () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(margen, 0, margen, 12),
              child: const Text(
                'Tus clientes ven las categorías en este orden. Arrastra o '
                'usa las flechas para cambiarlo. Toca el recuadro de una '
                'categoría para ponerle la foto que verán en la app.',
                style: TextStyle(color: ColoresPanel.neutro500),
              ),
            ),
            Flexible(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: margen),
                child: lista,
              ),
            ),
            const Divider(),
            Padding(
              padding: EdgeInsets.fromLTRB(margen, 12, margen, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (filas != null)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _nueva,
                            enabled: !_guardando,
                            textCapitalization: TextCapitalization.sentences,
                            onSubmitted: (_) => _agregar(),
                            decoration: InputDecoration(
                              labelText: 'Nueva categoría',
                              hintText: 'Cervezas',
                              isDense: true,
                              errorText: _errorNueva,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: _guardando ? null : _agregar,
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Agregar'),
                        ),
                      ],
                    ),
                  if (error != null) ...[
                    const SizedBox(height: 12),
                    CajaError(error),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: _guardando
                            ? null
                            : () => Navigator.of(context).pop(false),
                        child: const Text('Cancelar'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed:
                            filas != null && _hayCambios(filas) && !_guardando
                            ? _guardar
                            : null,
                        child: _guardando
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Guardar'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilaCategoria extends StatelessWidget {
  const _FilaCategoria({
    required this.indice,
    required this.total,
    required this.fila,
    required this.foto,
    required this.alElegirFoto,
    required this.alQuitarFoto,
    required this.productos,
    required this.aviso,
    required this.deshabilitado,
    required this.alSubir,
    required this.alBajar,
    required this.alCambiarVisible,
  });

  final int indice;
  final int total;
  final _Fila fila;

  /// Su foto, o null si no tiene.
  final Widget? foto;
  final VoidCallback alElegirFoto;
  final VoidCallback alQuitarFoto;
  final int productos;
  final String? aviso;
  final bool deshabilitado;
  final VoidCallback? alSubir;
  final VoidCallback? alBajar;
  final ValueChanged<bool> alCambiarVisible;

  @override
  Widget build(BuildContext context) {
    final aviso = this.aviso;
    final nombre = fila.nombre.text.trim().isEmpty
        ? 'categoría ${indice + 1}'
        : fila.nombre.text.trim();
    final arrastre = ReorderableDragStartListener(
      index: indice,
      enabled: !deshabilitado,
      child: Tooltip(
        message: 'Arrastra para mover $nombre',
        child: const Padding(
          padding: EdgeInsets.all(8),
          child: Icon(
            Icons.drag_indicator_rounded,
            color: ColoresPanel.neutro500,
          ),
        ),
      ),
    );
    final cuantos = fila.id == null
        ? 'Nueva: se crea al guardar.'
        : productos == 1
        ? '1 producto visible'
        : '$productos productos visibles';
    final controles = [
      IconButton(
        tooltip: 'Subir $nombre',
        onPressed: deshabilitado ? null : alSubir,
        icon: const Icon(Icons.arrow_upward_rounded, size: 20),
      ),
      IconButton(
        tooltip: 'Bajar $nombre',
        onPressed: deshabilitado ? null : alBajar,
        icon: const Icon(Icons.arrow_downward_rounded, size: 20),
      ),
      const SizedBox(width: 4),
      Tooltip(
        message: fila.activo
            ? 'Tus clientes la ven. Toca para ocultarla.'
            : 'Oculta para tus clientes. Toca para mostrarla.',
        child: Switch(
          value: fila.activo,
          onChanged: deshabilitado ? null : alCambiarVisible,
        ),
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: fila.activo ? ColoresPanel.blanco : ColoresPanel.neutro50,
        border: Border.all(color: ColoresPanel.neutro200),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.fromLTRB(4, 6, 8, 6),
      child: LayoutBuilder(
        builder: (context, limites) {
          // Con poco ancho el nombre se quedaba en dos letras: va en su
          // propia línea y los controles, debajo.
          final angosta = limites.maxWidth < 420;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  arrastre,
                  _FotoCategoria(
                    nombre: nombre,
                    foto: foto,
                    deshabilitado: deshabilitado,
                    alElegir: alElegirFoto,
                    alQuitar: alQuitarFoto,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: fila.nombre,
                      enabled: !deshabilitado,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        isDense: true,
                        labelText: angosta
                            ? 'Nombre'
                            : 'Nombre de la categoría ${indice + 1}',
                        helperText: angosta ? null : cuantos,
                      ),
                    ),
                  ),
                  if (!angosta) ...[const SizedBox(width: 4), ...controles],
                ],
              ),
              if (angosta)
                Padding(
                  // Desde el borde, bajo el asa y la foto: alineado con el
                  // nombre no quedaba sitio y se cortaba a "6 produc…".
                  padding: const EdgeInsets.only(left: 12, top: 2),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          cuantos,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: ColoresPanel.neutro500,
                          ),
                        ),
                      ),
                      ...controles,
                    ],
                  ),
                ),
              if (aviso != null)
                Padding(
                  padding: EdgeInsets.fromLTRB(angosta ? 12 : 102, 2, 8, 4),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.visibility_off_outlined,
                        size: 16,
                        color: ColoresPanel.aviso500,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          aviso,
                          style: const TextStyle(
                            fontSize: 13,
                            color: ColoresPanel.neutro700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Recuadro con la foto de una categoría. Sin foto, tocarlo deja elegir una;
/// con foto, abre un menú para cambiarla o quitarla.
class _FotoCategoria extends StatelessWidget {
  const _FotoCategoria({
    required this.nombre,
    required this.foto,
    required this.deshabilitado,
    required this.alElegir,
    required this.alQuitar,
  });

  final String nombre;
  final Widget? foto;
  final bool deshabilitado;
  final VoidCallback alElegir;
  final VoidCallback alQuitar;

  static const _lado = 48.0;

  @override
  Widget build(BuildContext context) {
    final foto = this.foto;
    final forma = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
      side: const BorderSide(color: ColoresPanel.neutro200),
    );
    final recuadro = Ink(
      width: _lado,
      height: _lado,
      decoration: ShapeDecoration(color: ColoresPanel.neutro50, shape: forma),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child:
            foto ??
            const Icon(
              Icons.add_photo_alternate_outlined,
              size: 22,
              color: ColoresPanel.neutro500,
            ),
      ),
    );

    if (foto == null) {
      return Tooltip(
        message: 'Subir foto de $nombre',
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: forma,
            onTap: deshabilitado ? null : alElegir,
            child: recuadro,
          ),
        ),
      );
    }
    return Material(
      type: MaterialType.transparency,
      child: PopupMenuButton<bool>(
        tooltip: 'Foto de $nombre',
        enabled: !deshabilitado,
        padding: EdgeInsets.zero,
        shape: forma,
        onSelected: (quitar) => quitar ? alQuitar() : alElegir(),
        itemBuilder: (_) => const [
          PopupMenuItem(value: false, child: Text('Cambiar foto')),
          PopupMenuItem(value: true, child: Text('Quitar foto')),
        ],
        child: recuadro,
      ),
    );
  }
}
