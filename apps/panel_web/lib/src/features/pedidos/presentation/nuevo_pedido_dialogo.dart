import 'package:core/core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/tema_panel.dart';
import '../../../shared/formato.dart';
import '../../../shared/textos.dart';
import '../../../shared/widgets/campos_en_fila.dart';
import '../../../shared/widgets/estados.dart';
import '../../../shared/widgets/selector_buscable.dart';
import '../../clientes/presentation/clientes_providers.dart';
import '../../productos/presentation/catalogo_providers.dart';
import '../domain/flujo_pedido.dart';
import '../domain/pedidos_repositorio.dart';
import 'pedidos_providers.dart';

/// Diálogo para tomar un pedido a nombre de un cliente (por teléfono o en
/// persona). El precio final, la lista y el crédito los aplica la base de
/// datos; aquí se muestra un total estimado.
class NuevoPedidoDialogo extends ConsumerStatefulWidget {
  const NuevoPedidoDialogo({super.key});

  /// Abre el diálogo. Devuelve el id del pedido creado, o null.
  static Future<String?> mostrar(BuildContext context) {
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const NuevoPedidoDialogo(),
    );
  }

  @override
  ConsumerState<NuevoPedidoDialogo> createState() => _NuevoPedidoDialogoState();
}

/// Una fila editable del pedido.
class _Linea {
  String? presentacionId;
  final cantidad = TextEditingController(text: '1');

  void dispose() => cantidad.dispose();
}

/// Una presentación que se puede pedir, con su producto.
typedef _Opcion = ({Presentacion presentacion, Producto producto});

class _NuevoPedidoDialogoState extends ConsumerState<NuevoPedidoDialogo> {
  final _formulario = GlobalKey<FormState>();
  final _nota = TextEditingController();
  final _lineas = <_Linea>[_Linea()];

  /// Una sola clave por diálogo: reintentar no crea otro pedido.
  final _clave = nuevaClaveIdempotencia();

  String? _clienteId;

  /// Dirección adicional del cliente a la que va el pedido. Null: la del
  /// negocio.
  String? _direccionId;
  DespachoPedido _despacho = DespachoPedido.reparto;
  CondicionPago _condicion = CondicionPago.contado;
  MetodoPago? _metodo;
  bool _guardando = false;
  String? _error;

  /// Tras el primer intento de guardar, cada campo se vuelve a revisar al
  /// corregirlo: el aviso de error desaparece apenas queda bien.
  bool _revisar = false;

  @override
  void dispose() {
    _nota.dispose();
    for (final linea in _lineas) {
      linea.dispose();
    }
    super.dispose();
  }

  /// Direcciones adicionales del cliente elegido. Vacío mientras cargan, si
  /// no tiene o si no se pudieron leer: el pedido va a la del negocio.
  List<DireccionEntrega> _otrasDirecciones(String? clienteId) {
    if (clienteId == null) return const [];
    return ref.watch(direccionesDeClienteProvider(clienteId)).value ?? const [];
  }

  /// La dirección adicional que de verdad viaja: solo con reparto y si el
  /// cliente la sigue teniendo.
  String? _direccionElegida(List<DireccionEntrega> otras) {
    if (_despacho != DespachoPedido.reparto) return null;
    return otras.any((d) => d.id == _direccionId) ? _direccionId : null;
  }

  Future<void> _guardar() async {
    if (_guardando) return;
    if (!_revisar) setState(() => _revisar = true);
    if (!(_formulario.currentState?.validate() ?? false)) return;
    final clienteId = _clienteId!;
    final direccionId = _direccionElegida(
      ref.read(direccionesDeClienteProvider(clienteId)).value ?? const [],
    );
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      final id = await ref
          .read(accionesPedidosProvider)
          .crearPedido(
            NuevoPedido(
              clienteId: clienteId,
              direccionEntregaId: direccionId,
              lineas: [
                for (final linea in _lineas)
                  LineaPedido(
                    presentacionId: linea.presentacionId!,
                    cantidad: parsearEntero(linea.cantidad.text)!,
                  ),
              ],
              despacho: _despacho,
              condicionPago: _condicion,
              metodoPago: _metodo,
              nota: _nota.text,
              claveIdempotencia: _clave,
            ),
          );
      if (mounted) Navigator.of(context).pop(id);
    } catch (e) {
      if (!mounted) return;
      // Por si falló porque el cliente borró la dirección elegida.
      ref.invalidate(direccionesDeClienteProvider(clienteId));
      setState(() {
        _guardando = false;
        _error = mensajeDePedidos(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final clientes = [
      for (final c
          in ref.watch(clientesProvider).value ?? const <ClienteNegocio>[])
        if (c.activo) c,
    ];
    final opciones = <_Opcion>[
      for (final producto
          in ref.watch(productosProvider).value ?? const <Producto>[])
        if (producto.activo)
          for (final presentacion in producto.presentaciones)
            if (presentacion.activo)
              (presentacion: presentacion, producto: producto),
    ];
    final porId = {for (final o in opciones) o.presentacion.id: o};
    final cliente = clientes.where((c) => c.id == _clienteId).firstOrNull;
    final clienteConCredito = cliente?.creditoHabilitado ?? false;
    final otrasDirecciones = _otrasDirecciones(cliente?.id);
    final direccionElegida = _direccionElegida(otrasDirecciones);
    final direccionDelNegocio = cliente?.direccion?.trim() ?? '';
    // Productos elegidos que solo se venden al contado, sin repetir.
    final soloContado = <String>{
      for (final linea in _lineas)
        if (porId[linea.presentacionId] case final o?
            when !o.producto.aceptaCredito)
          o.producto.nombre,
    };
    final puedeCredito = clienteConCredito && soloContado.isEmpty;
    final error = _error;
    // En celular la ventana aprovecha casi todo el ancho.
    final angosto = MediaQuery.sizeOf(context).width < 600;
    final margen = angosto ? 16.0 : 24.0;

    var total = 0;
    for (final linea in _lineas) {
      final opcion = porId[linea.presentacionId];
      final cantidad = parsearEntero(linea.cantidad.text);
      if (opcion != null && cantidad != null && cantidad > 0) {
        total += precioEstimado(opcion.presentacion, cantidad) * cantidad;
      }
    }

    return Dialog(
      insetPadding: EdgeInsets.all(angosto ? 12 : 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Form(
          key: _formulario,
          autovalidateMode: _revisar
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(margen, 20, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Nuevo pedido',
                        style: tema.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cerrar sin guardar',
                      onPressed: _guardando
                          ? null
                          : () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(margen, 8, margen, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Para cuando un cliente te pide por teléfono o en '
                        'persona. Queda como si lo hubiera hecho desde la app.',
                        style: tema.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 16),
                      SelectorBuscable<String>(
                        etiqueta: 'Cliente',
                        valor: _clienteId,
                        opciones: [
                          for (final c in clientes)
                            OpcionSelector(valor: c.id, texto: c.nombreNegocio),
                        ],
                        alCambiar: _guardando
                            ? null
                            : (v) => setState(() {
                                _clienteId = v;
                                _direccionId = null;
                                final elegido = clientes
                                    .where((c) => c.id == v)
                                    .firstOrNull;
                                if (!(elegido?.creditoHabilitado ?? false)) {
                                  _condicion = CondicionPago.contado;
                                }
                              }),
                        validator: (v) =>
                            v == null ? 'Elige un cliente.' : null,
                      ),
                      const SizedBox(height: 20),
                      Text('Productos', style: tema.textTheme.titleMedium),
                      const SizedBox(height: 12),
                      for (final (i, linea) in _lineas.indexed)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _filaLinea(i, linea, opciones, porId),
                        ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: _guardando
                              ? null
                              : () => setState(() => _lineas.add(_Linea())),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Agregar producto'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SelectorBuscable<DespachoPedido>(
                        etiqueta: 'Entrega',
                        valor: _despacho,
                        ayuda:
                            _despacho == DespachoPedido.reparto &&
                                cliente != null &&
                                direccionDelNegocio.isEmpty &&
                                direccionElegida == null
                            ? 'Este cliente no tiene dirección registrada.'
                            : null,
                        opciones: const [
                          OpcionSelector(
                            valor: DespachoPedido.reparto,
                            texto: 'Se lo llevamos (reparto)',
                          ),
                          OpcionSelector(
                            valor: DespachoPedido.recojo,
                            texto: 'Pasa a recogerlo',
                          ),
                        ],
                        alCambiar: _guardando
                            ? null
                            : (v) => setState(() => _despacho = v ?? _despacho),
                      ),
                      if (_despacho == DespachoPedido.reparto &&
                          otrasDirecciones.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        SelectorBuscable<String>(
                          etiqueta: 'Dirección de entrega',
                          valor: direccionElegida,
                          opciones: [
                            OpcionSelector(
                              valor: null,
                              texto: 'Dirección del negocio',
                              detalle: direccionDelNegocio.isEmpty
                                  ? 'Sin dirección registrada'
                                  : direccionDelNegocio,
                            ),
                            for (final otra in otrasDirecciones)
                              OpcionSelector(
                                valor: otra.id,
                                texto: otra.etiqueta,
                                detalle: otra.referencia == null
                                    ? otra.direccion
                                    : '${otra.direccion} · '
                                          'Ref.: ${otra.referencia}',
                              ),
                          ],
                          alCambiar: _guardando
                              ? null
                              : (v) => setState(() => _direccionId = v),
                        ),
                      ],
                      const SizedBox(height: 12),
                      CamposEnFila(
                        campos: [
                          SelectorBuscable<CondicionPago>(
                            etiqueta: 'Forma de pago',
                            valor: _condicion,
                            ayuda: cliente == null || puedeCredito
                                ? null
                                : !clienteConCredito
                                ? 'Este cliente no tiene crédito.'
                                : soloContado.length == 1
                                ? '${soloContado.first} solo se vende al '
                                      'contado.'
                                : '${soloContado.length} productos de este '
                                      'pedido solo se venden al contado.',
                            opciones: [
                              const OpcionSelector(
                                valor: CondicionPago.contado,
                                texto: 'Al contado',
                              ),
                              if (puedeCredito)
                                const OpcionSelector(
                                  valor: CondicionPago.credito,
                                  texto: 'A crédito',
                                ),
                            ],
                            alCambiar: _guardando
                                ? null
                                : (v) => setState(
                                    () => _condicion = v ?? _condicion,
                                  ),
                          ),
                          SelectorBuscable<MetodoPago>(
                            etiqueta: 'Piensa pagar con (opcional)',
                            valor: _metodo,
                            opciones: [
                              const OpcionSelector(
                                valor: null,
                                texto: 'No lo sé',
                              ),
                              for (final metodo in MetodoPago.values)
                                OpcionSelector(
                                  valor: metodo,
                                  texto: metodoPagoLegible(metodo),
                                ),
                            ],
                            alCambiar: _guardando
                                ? null
                                : (v) => setState(() => _metodo = v),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _nota,
                        enabled: !_guardando,
                        decoration: const InputDecoration(
                          labelText: 'Nota (opcional)',
                          hintText: 'Entregar antes del mediodía',
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        decoration: BoxDecoration(
                          color: ColoresPanel.primario50,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                cliente?.listaPreciosId == null
                                    ? 'Total estimado'
                                    : 'Total estimado (este cliente tiene '
                                          'lista de precios: puede ser menor)',
                                style: const TextStyle(
                                  color: ColoresPanel.primario900,
                                ),
                              ),
                            ),
                            Text(
                              total.formatoSoles,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: ColoresPanel.primario900,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (error != null) ...[
                        const SizedBox(height: 12),
                        CajaError(error),
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(margen, 12, margen, 20),
                // Si no caben en una fila (celular con letra grande), se
                // apilan en vez de salirse.
                child: OverflowBar(
                  alignment: MainAxisAlignment.end,
                  spacing: 12,
                  overflowSpacing: 8,
                  overflowAlignment: OverflowBarAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _guardando
                          ? null
                          : () => Navigator.of(context).pop(),
                      child: const Text('Cancelar'),
                    ),
                    FilledButton(
                      onPressed: _guardando ? null : _guardar,
                      child: _guardando
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Registrar pedido'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Segunda línea de un producto en la lista: marca y cuánto queda.
  String _detalleDe(_Opcion opcion) {
    final disponible = opcion.presentacion.disponiblePara(opcion.producto);
    final marca = opcion.producto.marca?.trim() ?? '';
    return [
      if (marca.isNotEmpty) marca,
      disponible > 0 ? 'Disponibles: $disponible' : 'Agotado',
      if (!opcion.producto.aceptaCredito) 'Solo contado',
    ].join(' · ');
  }

  Widget _filaLinea(
    int indice,
    _Linea linea,
    List<_Opcion> opciones,
    Map<String, _Opcion> porId,
  ) {
    final numero = indice + 1;
    final elegida = porId[linea.presentacionId];
    final disponible = elegida?.presentacion.disponiblePara(elegida.producto);

    final producto = SelectorBuscable<String>(
      etiqueta: 'Producto $numero',
      valor: linea.presentacionId,
      // Siempre con buscador: el catálogo crece.
      conBuscador: true,
      ayuda: disponible == null
          ? null
          : 'Disponibles: $disponible · '
                '${elegida!.presentacion.precioBaseCentimos.formatoSoles}'
                ' c/u',
      opciones: [
        for (final o in opciones)
          OpcionSelector(
            valor: o.presentacion.id,
            texto: '${o.producto.nombre} · ${o.presentacion.nombre}',
            detalle: _detalleDe(o),
            alFinal: o.presentacion.precioBaseCentimos.formatoSoles,
            habilitada: o.presentacion.disponiblePara(o.producto) > 0,
          ),
      ],
      alCambiar: _guardando
          ? null
          : (v) => setState(() {
              linea.presentacionId = v;
              // Con un producto que solo se vende al contado, el
              // pedido entero va al contado.
              if (!(porId[v]?.producto.aceptaCredito ?? true)) {
                _condicion = CondicionPago.contado;
              }
            }),
      validator: (v) => v == null ? 'Elige un producto.' : null,
    );
    final cantidad = TextFormField(
      controller: linea.cantidad,
      enabled: !_guardando,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      onChanged: (_) => setState(() {}),
      decoration: const InputDecoration(labelText: 'Cantidad'),
      validator: (v) {
        final cantidad = parsearEntero(v ?? '');
        if (cantidad == null || cantidad < 1) return 'Mínimo 1.';
        if (disponible != null && cantidad > disponible) {
          return 'Solo hay $disponible.';
        }
        return null;
      },
    );
    final quitar = Padding(
      padding: const EdgeInsets.only(top: 4),
      child: IconButton(
        tooltip: 'Quitar producto $numero',
        onPressed: _guardando || _lineas.length == 1
            ? null
            : () => setState(() => _lineas.removeAt(indice).dispose()),
        icon: const Icon(Icons.delete_outline),
      ),
    );

    return LayoutBuilder(
      builder: (context, limites) {
        // En celular el producto se quedaba en "Prod…": va en su propia
        // línea y la cantidad, debajo.
        if (limites.maxWidth < anchoFormularioAngosto) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              producto,
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: cantidad),
                  const SizedBox(width: 4),
                  quitar,
                ],
              ),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: producto),
            const SizedBox(width: 8),
            SizedBox(width: 110, child: cantidad),
            const SizedBox(width: 4),
            quitar,
          ],
        );
      },
    );
  }
}
