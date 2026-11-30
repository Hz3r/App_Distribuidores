import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../config/tema_panel.dart';
import '../formato.dart';

/// Una opción de un [SelectorBuscable].
class OpcionSelector<T> {
  const OpcionSelector({
    required this.valor,
    required this.texto,
    this.detalle,
    this.alFinal,
    this.habilitada = true,
  });

  /// Lo que se elige. Puede ser null ("Sin categoría", "No lo sé").
  final T? valor;

  /// Lo que se lee en la lista y en el campo. También es por lo que se busca.
  final String texto;

  /// Segunda línea, más pequeña ("Disponibles: 10").
  final String? detalle;

  /// Dato a la derecha de la fila (un precio).
  final String? alFinal;

  /// Si no, se ve pero no se puede elegir (un producto agotado).
  final bool habilitada;
}

/// Acción fija al pie de la lista ("Nueva categoría").
class AccionSelector {
  const AccionSelector({
    required this.texto,
    required this.alTocar,
    this.icono = Icons.add,
  });

  final String texto;
  final VoidCallback alTocar;
  final IconData icono;
}

/// Desde cuántas opciones aparece el buscador si no se indica.
const _opcionesSinBuscador = 7;

/// Campo para elegir una opción de una lista.
///
/// Reemplaza a `DropdownButtonFormField`: la lista se abre **debajo** del
/// campo y con su mismo ancho (no encima ni más ancha, que dentro de un
/// diálogo terminaba tapando el formulario), y con muchas opciones trae un
/// buscador. En pantallas angostas (menos de 600 px) se abre como hoja
/// inferior.
class SelectorBuscable<T> extends FormField<T> {
  SelectorBuscable({
    super.key,
    required this.etiqueta,
    required this.opciones,
    required T? valor,
    required this.alCambiar,
    super.validator,
    this.ayuda,
    this.conBuscador,
    this.accion,
  }) : super(
         initialValue: valor,
         enabled: alCambiar != null,
         builder: (campo) => (campo as _EstadoSelector<T>)._construir(),
       );

  final String etiqueta;
  final List<OpcionSelector<T>> opciones;

  /// Null deja el campo deshabilitado.
  final ValueChanged<T?>? alCambiar;

  /// Texto de ayuda bajo el campo.
  final String? ayuda;

  /// Por defecto, solo con más de 7 opciones.
  final bool? conBuscador;

  final AccionSelector? accion;

  @override
  FormFieldState<T> createState() => _EstadoSelector<T>();
}

class _EstadoSelector<T> extends FormFieldState<T> {
  final _claveTexto = GlobalKey();
  final _foco = FocusNode();

  SelectorBuscable<T> get _selector => widget as SelectorBuscable<T>;

  @override
  void initState() {
    super.initState();
    _foco.addListener(_alCambiarFoco);
  }

  @override
  void dispose() {
    _foco
      ..removeListener(_alCambiarFoco)
      ..dispose();
    super.dispose();
  }

  void _alCambiarFoco() => setState(() {});

  /// El valor lo lleva quien usa el campo: si lo cambia, el campo lo sigue.
  @override
  void didUpdateWidget(covariant FormField<T> anterior) {
    super.didUpdateWidget(anterior);
    if (widget.initialValue != anterior.initialValue &&
        widget.initialValue != value) {
      setValue(widget.initialValue);
    }
  }

  bool get _conBuscador =>
      _selector.conBuscador ?? _selector.opciones.length > _opcionesSinBuscador;

  /// El recuadro del campo (sin la ayuda ni el error de debajo), en
  /// coordenadas del navegador que mostrará la lista.
  Rect _recuadro(NavigatorState navegador) {
    final lienzo = navegador.context.findRenderObject();
    final campo = context.findRenderObject()! as RenderBox;
    final texto = _claveTexto.currentContext?.findRenderObject() as RenderBox?;
    final origen = campo.localToGlobal(Offset.zero, ancestor: lienzo);
    if (texto == null) return origen & campo.size;
    final arriba = texto.localToGlobal(Offset.zero, ancestor: lienzo).dy;
    // 14 es el relleno vertical del campo en el tema.
    return Rect.fromLTRB(
      origen.dx,
      arriba - 14,
      origen.dx + campo.size.width,
      arriba + texto.size.height + 14,
    );
  }

  Future<void> _abrir() async {
    final selector = _selector;
    final angosto = MediaQuery.sizeOf(context).width < 600;
    final _Eleccion<T>? eleccion;
    if (angosto) {
      eleccion = await showModalBottomSheet<_Eleccion<T>>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        backgroundColor: ColoresPanel.blanco,
        builder: (contexto) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(contexto).bottom,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(contexto).height * 0.8,
            ),
            child: OpcionesSelector<T>(
              titulo: selector.etiqueta,
              opciones: selector.opciones,
              valor: value,
              conBuscador: _conBuscador,
              accion: selector.accion,
              altoFila: 56,
            ),
          ),
        ),
      );
    } else {
      final navegador = Navigator.of(context);
      eleccion = await navegador.push(
        _RutaLista<T>(
          ancla: _recuadro(navegador),
          contenido: OpcionesSelector<T>(
            opciones: selector.opciones,
            valor: value,
            conBuscador: _conBuscador,
            accion: selector.accion,
            altoLista: 320,
          ),
        ),
      );
    }
    if (!mounted || eleccion == null) return;
    if (eleccion.esAccion) {
      selector.accion?.alTocar();
      return;
    }
    didChange(eleccion.valor);
    selector.alCambiar?.call(eleccion.valor);
  }

  Widget _construir() {
    final selector = _selector;
    final activo = selector.alCambiar != null;
    final elegida = selector.opciones
        .where((o) => o.valor == value)
        .firstOrNull;
    final tema = Theme.of(context);

    return Semantics(
      button: true,
      enabled: activo,
      child: InkWell(
        focusNode: _foco,
        onTap: activo ? _abrir : null,
        borderRadius: BorderRadius.circular(12),
        child: InputDecorator(
          isEmpty: elegida == null,
          isFocused: _foco.hasFocus,
          decoration: InputDecoration(
            labelText: selector.etiqueta,
            helperText: selector.ayuda,
            helperMaxLines: 2,
            errorText: errorText,
            enabled: activo,
            suffixIcon: const Icon(Icons.expand_more),
          ),
          child: Text(
            elegida?.texto ?? '',
            key: _claveTexto,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tema.textTheme.bodyLarge?.copyWith(
              color: activo ? ColoresPanel.neutro900 : ColoresPanel.neutro500,
            ),
          ),
        ),
      ),
    );
  }
}

/// Lo que devuelve la lista al cerrarse: una opción o la acción del pie.
class _Eleccion<T> {
  const _Eleccion.valor(this.valor) : esAccion = false;
  const _Eleccion.accion() : valor = null, esAccion = true;

  final T? valor;
  final bool esAccion;
}

/// La lista que se abre bajo el campo, pegada a él y de su mismo ancho.
class _RutaLista<T> extends PopupRoute<_Eleccion<T>> {
  _RutaLista({required this.ancla, required this.contenido});

  final Rect ancla;
  final Widget contenido;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => 'Cerrar la lista';

  @override
  Duration get transitionDuration => const Duration(milliseconds: 120);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return CustomSingleChildLayout(
      delegate: _BajoElCampo(ancla),
      child: FadeTransition(
        opacity: animation,
        child: Material(
          color: ColoresPanel.blanco,
          elevation: 8,
          shadowColor: const Color(0x520F172A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: ColoresPanel.neutro200),
          ),
          clipBehavior: Clip.antiAlias,
          child: contenido,
        ),
      ),
    );
  }
}

/// Coloca la lista 4 px bajo el campo, con su ancho. Si abajo no cabe y
/// arriba hay más sitio, la pone encima.
class _BajoElCampo extends SingleChildLayoutDelegate {
  _BajoElCampo(this.ancla);

  final Rect ancla;

  static const _separacion = 4.0;
  static const _margen = 16.0;

  double _abajo(Size pantalla) =>
      pantalla.height - ancla.bottom - _separacion - _margen;

  double get _arriba => ancla.top - _separacion - _margen;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final alto = math.max(_abajo(constraints.biggest), _arriba);
    return BoxConstraints.tightFor(width: ancla.width)
        .copyWith(minHeight: 0, maxHeight: math.max(alto, 96));
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final cabeAbajo = childSize.height <= _abajo(size);
    if (cabeAbajo || _abajo(size) >= _arriba) {
      return Offset(ancla.left, ancla.bottom + _separacion);
    }
    return Offset(ancla.left, ancla.top - _separacion - childSize.height);
  }

  @override
  bool shouldRelayout(_BajoElCampo anterior) => anterior.ancla != ancla;
}

/// El contenido de la lista: buscador, opciones y acción al pie. Se cierra
/// devolviendo lo elegido.
@visibleForTesting
class OpcionesSelector<T> extends StatefulWidget {
  const OpcionesSelector({
    super.key,
    required this.opciones,
    required this.valor,
    required this.conBuscador,
    this.accion,
    this.titulo,
    this.altoLista,
    this.altoFila = 44,
  });

  final List<OpcionSelector<T>> opciones;
  final T? valor;
  final bool conBuscador;
  final AccionSelector? accion;

  /// Solo en la hoja inferior: ahí el campo queda tapado.
  final String? titulo;

  /// Alto máximo de la lista; sin él, ocupa lo que le den.
  final double? altoLista;
  final double altoFila;

  @override
  State<OpcionesSelector<T>> createState() => _OpcionesSelectorState<T>();
}

class _OpcionesSelectorState<T> extends State<OpcionesSelector<T>> {
  final _busqueda = TextEditingController();

  @override
  void dispose() {
    _busqueda.dispose();
    super.dispose();
  }

  void _elegir(OpcionSelector<T> opcion) =>
      Navigator.of(context).pop(_Eleccion<T>.valor(opcion.valor));

  /// Las opciones que coinciden con lo escrito ahora mismo.
  List<OpcionSelector<T>> _visibles() {
    final buscado = normalizarBusqueda(_busqueda.text);
    return [
      for (final o in widget.opciones)
        if (buscado.isEmpty ||
            normalizarBusqueda('${o.texto} ${o.detalle ?? ''}')
                .contains(buscado))
          o,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final visibles = _visibles();
    final titulo = widget.titulo;
    final accion = widget.accion;
    final altoLista = widget.altoLista;

    Widget lista = visibles.isEmpty
        ? Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Nada coincide con «${_busqueda.text.trim()}».',
              style: const TextStyle(color: ColoresPanel.neutro500),
            ),
          )
        : ListView.builder(
            shrinkWrap: true,
            padding: const EdgeInsets.all(4),
            itemCount: visibles.length,
            itemBuilder: (_, i) => _fila(visibles[i]),
          );
    if (altoLista != null) {
      lista = ConstrainedBox(
        constraints: BoxConstraints(maxHeight: altoLista),
        child: lista,
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (titulo != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(
              titulo,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: ColoresPanel.neutro900,
              ),
            ),
          ),
        if (widget.conBuscador) ...[
          TextField(
            controller: _busqueda,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) {
              final primera = _visibles()
                  .where((o) => o.habilitada)
                  .firstOrNull;
              if (primera != null) _elegir(primera);
            },
            decoration: const InputDecoration(
              hintText: 'Buscar',
              prefixIcon: Icon(Icons.search),
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
            ),
          ),
          const Divider(),
        ],
        Flexible(child: lista),
        if (accion != null) ...[
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(4),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => Navigator.of(context).pop(_Eleccion<T>.accion()),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: widget.altoFila),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      Icon(
                        accion.icono,
                        size: 18,
                        color: ColoresPanel.primario500,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        accion.texto,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: ColoresPanel.primario500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _fila(OpcionSelector<T> opcion) {
    final elegida = opcion.valor == widget.valor;
    final color = !opcion.habilitada
        ? ColoresPanel.neutro500
        : elegida
        ? ColoresPanel.primario700
        : ColoresPanel.neutro900;
    final detalle = opcion.detalle;
    final alFinal = opcion.alFinal;

    return Ink(
      decoration: BoxDecoration(
        color: elegida ? ColoresPanel.primario100 : null,
        borderRadius: BorderRadius.circular(8),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: opcion.habilitada ? () => _elegir(opcion) : null,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: widget.altoFila),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        opcion.texto,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: elegida
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: color,
                        ),
                      ),
                      if (detalle != null)
                        Text(
                          detalle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: ColoresPanel.neutro500,
                          ),
                        ),
                    ],
                  ),
                ),
                if (alFinal != null) ...[
                  const SizedBox(width: 12),
                  Text(
                    alFinal,
                    style: TextStyle(fontWeight: FontWeight.w600, color: color),
                  ),
                ],
                if (elegida) ...[
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.check,
                    size: 18,
                    color: ColoresPanel.primario700,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
