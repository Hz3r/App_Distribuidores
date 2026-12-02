import 'package:core/core.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../shared/tema_app.dart';
import '../../domain/opciones_pedido.dart';

/// "Entrega y pago": reparto o recojo (con la dirección de la bodega),
/// contado o crédito, método de pago y nota. No decide nada: muestra
/// [opciones] y avisa los cambios con [alCambiar]. Con [habilitado] en
/// `false` no se puede cambiar nada.
class TarjetaEntregaPago extends StatefulWidget {
  const TarjetaEntregaPago({
    required this.opciones,
    required this.alCambiar,
    required this.habilitado,
    required this.direccion,
    required this.alCambiarDireccion,
    required this.creditoHabilitado,
    required this.productosSoloContado,
    required this.creditoDisponible,
    required this.consultandoCredito,
    required this.falloCredito,
    required this.creditoInsuficiente,
    required this.alReintentarCredito,
    super.key,
  });

  final OpcionesPedido opciones;
  final ValueChanged<OpcionesPedido> alCambiar;
  final bool habilitado;

  /// Dirección guardada de la bodega; `null` o en blanco si no tiene.
  final String? direccion;
  final VoidCallback alCambiarDireccion;

  /// La bodega puede pedir a crédito: solo entonces existe esa opción.
  final bool creditoHabilitado;

  /// Productos del carrito que solo se venden al contado. Con alguno,
  /// "Crédito" se ve pero no se puede elegir, y se dice por qué.
  final List<String> productosSoloContado;

  /// `null` mientras no se conoce (consultando o con error).
  final int? creditoDisponible;
  final bool consultandoCredito;
  final bool falloCredito;

  /// El total del carrito supera [creditoDisponible].
  final bool creditoInsuficiente;
  final VoidCallback alReintentarCredito;

  @override
  State<TarjetaEntregaPago> createState() => _TarjetaEntregaPagoState();
}

class _TarjetaEntregaPagoState extends State<TarjetaEntregaPago> {
  late final TextEditingController _nota;

  @override
  void initState() {
    super.initState();
    _nota = TextEditingController(text: widget.opciones.nota);
  }

  @override
  void didUpdateWidget(TarjetaEntregaPago anterior) {
    super.didUpdateWidget(anterior);
    // La nota puede cambiar desde fuera (se reinicia con el carrito).
    if (_nota.text != widget.opciones.nota) _nota.text = widget.opciones.nota;
  }

  @override
  void dispose() {
    _nota.dispose();
    super.dispose();
  }

  OpcionesPedido get _opciones => widget.opciones;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final suave = textos.bodyMedium?.copyWith(color: ColoresApp.textoSuave);
    final direccion = widget.direccion?.trim() ?? '';
    final alCambiar = widget.habilitado ? widget.alCambiar : null;
    final soloContado = widget.productosSoloContado;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: ColoresApp.borde),
        borderRadius: BorderRadius.circular(radioApp),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Entrega y pago',
            style: textos.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          _Opciones<DespachoPedido>(
            valores: DespachoPedido.values.reversed.toList(),
            elegido: _opciones.despacho,
            etiqueta: (d) => switch (d) {
              DespachoPedido.reparto => 'Reparto',
              DespachoPedido.recojo => 'Recojo',
            },
            alElegir: alCambiar == null
                ? null
                : (d) => alCambiar(_opciones.copyWith(despacho: d)),
          ),
          if (_opciones.despacho == DespachoPedido.reparto) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 20,
                  color: ColoresApp.textoSuave,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    direccion.isEmpty ? 'Sin dirección registrada' : direccion,
                    style: direccion.isEmpty ? suave : textos.bodyMedium,
                  ),
                ),
                TextButton(
                  onPressed: widget.alCambiarDireccion,
                  child: const Text('Cambiar'),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          _Opciones<CondicionPago>(
            valores: widget.creditoHabilitado
                ? CondicionPago.values
                : const [CondicionPago.contado],
            elegido: _opciones.condicion,
            deshabilitados: soloContado.isEmpty
                ? const {}
                : const {CondicionPago.credito},
            etiqueta: (c) => switch (c) {
              CondicionPago.contado => 'Contado',
              CondicionPago.credito => 'Crédito',
            },
            alElegir: alCambiar == null
                ? null
                : (c) => alCambiar(_opciones.copyWith(condicion: c)),
          ),
          if (widget.creditoHabilitado && soloContado.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              '${avisoSoloContado(soloContado)} Para pagar a crédito, '
              '${soloContado.length == 1 ? 'quítalo' : 'quítalos'} del '
              'carrito.',
              style: suave,
            ),
          ] else if (widget.creditoHabilitado) ...[
            const SizedBox(height: 2),
            _LineaCredito(
              disponible: widget.creditoDisponible,
              consultando: widget.consultandoCredito,
              fallo: widget.falloCredito,
              insuficiente:
                  _opciones.condicion == CondicionPago.credito &&
                  widget.creditoInsuficiente,
              alReintentar: widget.alReintentarCredito,
            ),
          ],
          const SizedBox(height: 12),
          Text('Pago', style: suave),
          const SizedBox(height: 4),
          _Opciones<MetodoPago>(
            valores: MetodoPago.values,
            elegido: _opciones.metodo,
            etiqueta: (m) => switch (m) {
              MetodoPago.efectivo => 'Efectivo',
              MetodoPago.billeteraDigital => 'Yape/Plin',
              MetodoPago.transferencia => 'Transferencia',
            },
            alElegir: alCambiar == null
                ? null
                : (m) => alCambiar(_opciones.copyWith(metodo: m)),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nota,
            enabled: widget.habilitado,
            maxLength: largoMaximoNota,
            maxLines: 2,
            minLines: 1,
            textCapitalization: TextCapitalization.sentences,
            inputFormatters: [
              LengthLimitingTextInputFormatter(largoMaximoNota),
            ],
            onChanged: (texto) =>
                widget.alCambiar(_opciones.copyWith(nota: texto)),
            decoration: InputDecoration(
              labelText: 'Nota para el distribuidor (opcional)',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(radioApp),
                borderSide: const BorderSide(color: ColoresApp.borde),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(radioApp),
                borderSide: const BorderSide(color: ColoresApp.borde),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Disponible S/ 320.00", "Consultando crédito…" o el error con
/// "Reintentar".
class _LineaCredito extends StatelessWidget {
  const _LineaCredito({
    required this.disponible,
    required this.consultando,
    required this.fallo,
    required this.insuficiente,
    required this.alReintentar,
  });

  final int? disponible;
  final bool consultando;
  final bool fallo;
  final bool insuficiente;
  final VoidCallback alReintentar;

  @override
  Widget build(BuildContext context) {
    final estilo = Theme.of(context).textTheme.bodyMedium;
    final disponible = this.disponible;
    if (disponible != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Disponible ${disponible.formatoSoles}',
            style: estilo?.copyWith(
              color: insuficiente ? ColoresApp.error : ColoresApp.textoSuave,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (insuficiente)
            Text(
              'El total supera tu crédito disponible.',
              style: estilo?.copyWith(color: ColoresApp.error),
            ),
        ],
      );
    }
    if (fallo) {
      return Row(
        children: [
          Expanded(
            child: Text(
              'No pudimos cargar tu crédito',
              style: estilo?.copyWith(color: ColoresApp.error),
            ),
          ),
          TextButton(onPressed: alReintentar, child: const Text('Reintentar')),
        ],
      );
    }
    return Text(
      consultando
          ? 'Consultando crédito…'
          : 'Sin límite de crédito configurado',
      style: estilo?.copyWith(color: ColoresApp.textoSuave),
    );
  }
}

/// Fila de opciones excluyentes, como las de la presentación del detalle.
class _Opciones<T> extends StatelessWidget {
  const _Opciones({
    required this.valores,
    required this.elegido,
    required this.etiqueta,
    required this.alElegir,
    this.deshabilitados = const {},
  });

  final List<T> valores;
  final T elegido;
  final String Function(T) etiqueta;

  /// Opciones que se ven pero no se pueden elegir.
  final Set<T> deshabilitados;

  /// `null` deja todas deshabilitadas.
  final ValueChanged<T>? alElegir;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final valor in valores)
          ChoiceChip(
            label: Text(etiqueta(valor)),
            selected: valor == elegido,
            showCheckmark: false,
            onSelected: alElegir == null || deshabilitados.contains(valor)
                ? null
                : (_) => alElegir!(valor),
            backgroundColor: Colors.white,
            selectedColor: ColoresApp.azul,
            labelStyle: TextStyle(
              color: valor == elegido ? Colors.white : ColoresApp.texto,
              fontWeight: FontWeight.w600,
            ),
            side: BorderSide(
              color: valor == elegido ? ColoresApp.azul : ColoresApp.borde,
            ),
            shape: const StadiumBorder(),
          ),
      ],
    );
  }
}
