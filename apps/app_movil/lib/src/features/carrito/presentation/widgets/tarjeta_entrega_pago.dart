import 'package:core/core.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../shared/tema_app.dart';
import '../../domain/opciones_pedido.dart';

/// "Entrega y pago": reparto o recojo (con la dirección de entrega),
/// contado o crédito, método de pago, el comprobante si hace falta y la
/// nota. No decide nada: muestra [opciones] y avisa los cambios con
/// [alCambiar]. Con [habilitado] en `false` no se puede cambiar nada.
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
    required this.creditoBloqueado,
    required this.alReintentarCredito,
    required this.pideComprobante,
    required this.subiendoComprobante,
    required this.alAdjuntarComprobante,
    this.etiquetaDireccion,
    super.key,
  });

  final OpcionesPedido opciones;
  final ValueChanged<OpcionesPedido> alCambiar;
  final bool habilitado;

  /// Dirección a la que va el pedido (la elegida o la del negocio); `null`
  /// o en blanco si no hay ninguna.
  final String? direccion;

  /// Nombre de la dirección elegida ("Almacén"); `null` si es la del
  /// negocio.
  final String? etiquetaDireccion;
  final VoidCallback alCambiarDireccion;

  /// El pedido necesita comprobante de pago (ver `exigeComprobante`): se
  /// muestra la sección para adjuntarlo. Si ya hay uno, está en
  /// [opciones].
  final bool pideComprobante;

  /// Se está eligiendo o subiendo el comprobante.
  final bool subiendoComprobante;
  final VoidCallback alAdjuntarComprobante;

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

  /// Tiene deuda vencida: la base no deja pedir a crédito.
  final bool creditoBloqueado;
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
    final etiqueta = widget.etiquetaDireccion?.trim() ?? '';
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
                    direccion.isEmpty
                        ? 'Sin dirección registrada'
                        : etiqueta.isEmpty
                        ? direccion
                        : '$etiqueta: $direccion',
                    style: direccion.isEmpty ? suave : textos.bodyMedium,
                  ),
                ),
                TextButton(
                  onPressed: widget.habilitado
                      ? widget.alCambiarDireccion
                      : null,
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
              bloqueado: widget.creditoBloqueado,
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
          if (widget.pideComprobante) ...[
            const SizedBox(height: 12),
            _SeccionComprobante(
              metodo: _opciones.metodo,
              adjunto: _opciones.comprobanteRuta != null,
              subiendo: widget.subiendoComprobante,
              alAdjuntar: widget.habilitado
                  ? widget.alAdjuntarComprobante
                  : null,
              alQuitar: alCambiar == null
                  ? null
                  : () => alCambiar(_opciones.copyWith(comprobanteRuta: null)),
            ),
          ] else if (_opciones.condicion == CondicionPago.credito) ...[
            const SizedBox(height: 8),
            Text(
              'A crédito tu pedido se envía directo, sin comprobante.',
              style: suave,
            ),
          ],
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

/// El comprobante de un pago al contado por Yape/Plin o transferencia: la
/// explicación y "Adjuntar comprobante" o, ya adjunto, la confirmación con
/// "Reemplazar" y quitar. Sin él no se puede confirmar el pedido.
class _SeccionComprobante extends StatelessWidget {
  const _SeccionComprobante({
    required this.metodo,
    required this.adjunto,
    required this.subiendo,
    required this.alAdjuntar,
    required this.alQuitar,
  });

  final MetodoPago metodo;
  final bool adjunto;
  final bool subiendo;

  /// `null` deja el botón deshabilitado.
  final VoidCallback? alAdjuntar;
  final VoidCallback? alQuitar;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final pago = metodo == MetodoPago.transferencia
        ? 'tu transferencia'
        : 'tu pago por Yape o Plin';
    final Widget contenido;
    if (subiendo) {
      contenido = Row(
        children: [
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text('Subiendo comprobante…', style: textos.bodyMedium),
          ),
        ],
      );
    } else if (adjunto) {
      contenido = Row(
        children: [
          const Icon(Icons.check_circle, color: ColoresApp.exito),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Comprobante adjunto',
              style: textos.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          TextButton(onPressed: alAdjuntar, child: const Text('Reemplazar')),
          IconButton(
            tooltip: 'Quitar comprobante',
            onPressed: alQuitar,
            icon: const Icon(Icons.close, size: 20),
          ),
        ],
      );
    } else {
      contenido = OutlinedButton.icon(
        onPressed: alAdjuntar,
        icon: const Icon(Icons.attach_file),
        label: const Text('Adjuntar comprobante'),
      );
    }
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: adjunto ? ColoresApp.fondoExito : context.marca.suave,
        borderRadius: BorderRadius.circular(radioApp),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Comprobante de pago',
            style: textos.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(
            adjunto
                ? 'Tu distribuidor lo revisará al recibir el pedido.'
                : 'Adjunta la captura o la foto de $pago para enviar el '
                      'pedido.',
            style: textos.bodyMedium,
          ),
          const SizedBox(height: 8),
          contenido,
        ],
      ),
    );
  }
}

/// "Bloqueado por deuda vencida", "Disponible S/ 320.00", "Consultando
/// crédito…" o el error con "Reintentar".
class _LineaCredito extends StatelessWidget {
  const _LineaCredito({
    required this.disponible,
    required this.consultando,
    required this.fallo,
    required this.insuficiente,
    required this.bloqueado,
    required this.alReintentar,
  });

  final int? disponible;
  final bool bloqueado;
  final bool consultando;
  final bool fallo;
  final bool insuficiente;
  final VoidCallback alReintentar;

  @override
  Widget build(BuildContext context) {
    final estilo = Theme.of(context).textTheme.bodyMedium;
    final disponible = this.disponible;
    if (bloqueado) {
      return Text(
        'Bloqueado por deuda vencida',
        style: estilo?.copyWith(
          color: ColoresApp.error,
          fontWeight: FontWeight.w600,
        ),
      );
    }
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
            selectedColor: context.marca.primario,
            labelStyle: TextStyle(
              color: valor == elegido
                  ? context.marca.sobrePrimario
                  : ColoresApp.texto,
              fontWeight: FontWeight.w600,
            ),
            side: BorderSide(
              color: valor == elegido
                  ? context.marca.primario
                  : ColoresApp.borde,
            ),
            shape: const StadiumBorder(),
          ),
      ],
    );
  }
}
