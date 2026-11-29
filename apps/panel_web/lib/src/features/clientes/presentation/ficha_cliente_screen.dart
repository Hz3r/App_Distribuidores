import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/rutas.dart';
import '../../../config/tema_panel.dart';
import '../../../shared/formato.dart';
import '../../../shared/textos.dart';
import '../../../shared/widgets/estados.dart';
import '../../../shared/widgets/etiqueta.dart';
import '../../../shared/widgets/pagina_panel.dart';
import '../../../shared/widgets/tarjeta_indicador.dart';
import '../../../shared/widgets/tarjeta_seccion.dart';
import '../../pedidos/domain/flujo_pedido.dart';
import '../../pedidos/presentation/pedido_detalle.dart';
import '../../pedidos/presentation/pedidos_providers.dart';
import '../domain/cuenta_cliente.dart';
import 'cliente_formulario.dart';
import 'clientes_providers.dart';

/// Ficha de un cliente: cuánto compra, cuánto debe, sus pedidos y sus
/// pagos. Entran el admin y el vendedor.
class FichaClienteScreen extends ConsumerWidget {
  const FichaClienteScreen({required this.clienteId, super.key});

  final String clienteId;

  void _volver(BuildContext context) =>
      GoRouter.maybeOf(context)?.go(AppRutas.clientes);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final consulta = ref.watch(clientesProvider);
    final cliente = consulta.value?.where((c) => c.id == clienteId).firstOrNull;

    if (cliente == null) {
      return PaginaPanel(
        titulo: 'Cliente',
        alVolver: () => _volver(context),
        child: switch (consulta) {
          AsyncValue(hasValue: true) => EstadoAviso(
            icono: Icons.person_search_outlined,
            titulo: 'No encontramos este cliente',
            mensaje: 'Puede que ya no exista. Vuelve a la lista de clientes.',
            accion: OutlinedButton(
              onPressed: () => _volver(context),
              child: const Text('Volver a Clientes'),
            ),
          ),
          AsyncValue(hasError: true) => EstadoAviso.error(
            alReintentar: () => ref.invalidate(clientesProvider),
          ),
          _ => const EstadoCarga(),
        },
      );
    }

    final datos = [
      if (cliente.documento case final doc?)
        '${doc.length == 8 ? 'DNI' : 'RUC'} $doc',
      if (cliente.telefono case final tel?) 'Cel. $tel',
      if (!cliente.activo) 'Inactivo',
    ];

    return PaginaPanel(
      titulo: cliente.nombreNegocio,
      descripcion: datos.isEmpty ? 'Cliente' : datos.join(' · '),
      alVolver: () => _volver(context),
      acciones: [
        OutlinedButton.icon(
          onPressed: () async {
            final avisos = ScaffoldMessenger.maybeOf(context);
            final guardado = await ClienteFormulario.mostrar(context, cliente);
            if (guardado == true) {
              avisos?.showSnackBar(
                const SnackBar(content: Text('Cambios guardados.')),
              );
            }
          },
          icon: const Icon(Icons.edit_outlined, size: 18),
          label: const Text('Editar'),
        ),
      ],
      child: _Cuerpo(cliente: cliente),
    );
  }
}

class _Cuerpo extends ConsumerWidget {
  const _Cuerpo({required this.cliente});

  final ClienteNegocio cliente;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final consulta = ref.watch(pedidosDeClienteProvider(cliente.id));
    final pedidos = consulta.value;
    if (pedidos == null) {
      return consulta.hasError
          ? EstadoAviso.error(
              alReintentar: () =>
                  ref.invalidate(pedidosDeClienteProvider(cliente.id)),
            )
          : const EstadoCarga();
    }
    final ahora = ref.watch(relojProvider)();
    final cuenta = cuentaDe(cliente, pedidos, ahora);

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Indicadores(cuenta: cuenta),
          const SizedBox(height: 16),
          if (cliente.direccion != null || cliente.referencia != null) ...[
            TarjetaSeccion(
              titulo: 'Entrega',
              child: Wrap(
                spacing: 40,
                runSpacing: 16,
                children: [
                  if (cliente.direccion case final direccion?)
                    DatoFijo(etiqueta: 'Dirección', valor: direccion),
                  if (cliente.referencia case final referencia?)
                    DatoFijo(etiqueta: 'Referencia', valor: referencia),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          _Pedidos(pedidos: pedidos, ahora: ahora),
          const SizedBox(height: 16),
          _Pagos(
            clienteId: cliente.id,
            numeros: {for (final p in pedidos) p.id: p.numero},
          ),
        ],
      ),
    );
  }
}

class _Indicadores extends StatelessWidget {
  const _Indicadores({required this.cuenta});

  final CuentaCliente cuenta;

  @override
  Widget build(BuildContext context) {
    final deuda = cuenta.deuda;
    final credito = cuenta.credito;
    final primero = cuenta.primerPedido;

    final tarjetas = [
      TarjetaIndicador(
        etiqueta: 'Compras del mes',
        valor: cuenta.comprasMesCentimos.formatoSoles,
        icono: Icons.shopping_bag_outlined,
        detalle: Text(
          cuenta.pedidosMes == 1
              ? '1 pedido este mes.'
              : '${cuenta.pedidosMes} pedidos este mes.',
        ),
      ),
      TarjetaIndicador(
        etiqueta: 'Compras en total',
        valor: cuenta.comprasTotalCentimos.formatoSoles,
        icono: Icons.trending_up_rounded,
        detalle: Text(
          primero == null
              ? 'Aún no compra.'
              : '${cuenta.pedidosTotal == 1 ? '1 pedido' : '${cuenta.pedidosTotal} pedidos'}'
                    ' desde el ${fechaCorta(primero)}.',
        ),
      ),
      TarjetaIndicador(
        etiqueta: 'Por cobrar',
        valor: deuda.porCobrarCentimos.formatoSoles,
        icono: Icons.payments_outlined,
        tono: deuda.tieneVencido ? TonoEtiqueta.peligro : TonoEtiqueta.info,
        detalle: deuda.tieneVencido
            ? Text(
                'Vencido ${deuda.vencidoCentimos.formatoSoles}.',
                style: const TextStyle(
                  color: ColoresPanel.peligro500,
                  fontWeight: FontWeight.w600,
                ),
              )
            : Text(deuda.tieneDeuda ? 'Nada vencido.' : 'Todo cobrado.'),
      ),
      if (credito == null)
        const TarjetaIndicador(
          etiqueta: 'Forma de pago',
          valor: 'Contado',
          icono: Icons.credit_card_off_outlined,
          tono: TonoEtiqueta.neutro,
          detalle: Text('No tiene crédito.'),
        )
      else
        TarjetaIndicador(
          etiqueta: 'Crédito disponible',
          valor: credito.disponibleCentimos.formatoSoles,
          icono: Icons.account_balance_wallet_outlined,
          tono: credito.disponibleCentimos == 0
              ? TonoEtiqueta.aviso
              : TonoEtiqueta.exito,
          detalle: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: credito.proporcionUsada,
                  minHeight: 6,
                  color: credito.disponibleCentimos == 0
                      ? ColoresPanel.aviso500
                      : ColoresPanel.primario500,
                  backgroundColor: ColoresPanel.neutro100,
                  semanticsLabel:
                      'Crédito usado: ${credito.usadoCentimos.formatoSoles} '
                      'de ${credito.limiteCentimos.formatoSoles}',
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Usó ${credito.usadoCentimos.formatoSoles} de '
                '${credito.limiteCentimos.formatoSoles} · paga en '
                '${credito.plazoDias == 1 ? '1 día' : '${credito.plazoDias} días'}.',
              ),
            ],
          ),
        ),
    ];

    return LayoutBuilder(
      builder: (context, limites) {
        final ancho = limites.maxWidth;
        final columnas = ancho >= 960
            ? 4
            : ancho >= 520
            ? 2
            : 1;
        const hueco = 16.0;
        // Por filas, y cada fila con todas sus tarjetas del mismo alto (la
        // de crédito lleva una barra y queda más alta).
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < tarjetas.length; i += columnas) ...[
              if (i > 0) const SizedBox(height: hueco),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var j = i; j < i + columnas; j++) ...[
                      if (j > i) const SizedBox(width: hueco),
                      Expanded(
                        child: j < tarjetas.length
                            ? tarjetas[j]
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Pedidos del cliente, del más nuevo al más antiguo, de 20 en 20.
class _Pedidos extends ConsumerStatefulWidget {
  const _Pedidos({required this.pedidos, required this.ahora});

  final List<Pedido> pedidos;
  final DateTime ahora;

  @override
  ConsumerState<_Pedidos> createState() => _PedidosState();
}

class _PedidosState extends ConsumerState<_Pedidos> {
  static const _tanda = 20;
  int _visibles = _tanda;

  void _abrir(Pedido pedido) {
    ref
        .read(pedidoPorAbrirProvider.notifier)
        .abrir(pedido.id, grupo: grupoDe(pedido.estado));
    GoRouter.maybeOf(context)?.go(AppRutas.pedidos);
  }

  @override
  Widget build(BuildContext context) {
    final pedidos = widget.pedidos;
    final visibles = pedidos.take(_visibles).toList();
    return TarjetaSeccion(
      titulo: pedidos.length == 1 ? '1 pedido' : '${pedidos.length} pedidos',
      descripcion: pedidos.isEmpty
          ? null
          : 'Toca un pedido para atenderlo o cobrarlo en Pedidos.',
      child: pedidos.isEmpty
          ? const Text(
              'Aún no tiene pedidos.',
              style: TextStyle(color: ColoresPanel.neutro500),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, pedido) in visibles.indexed) ...[
                  if (i > 0) const Divider(height: 1),
                  _FilaPedido(
                    pedido: pedido,
                    ahora: widget.ahora,
                    alTocar: () => _abrir(pedido),
                  ),
                ],
                if (pedidos.length > _visibles) ...[
                  const SizedBox(height: 12),
                  Center(
                    child: OutlinedButton.icon(
                      onPressed: () => setState(() => _visibles += _tanda),
                      icon: const Icon(Icons.expand_more_rounded),
                      label: const Text('Ver pedidos más antiguos'),
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}

class _FilaPedido extends StatelessWidget {
  const _FilaPedido({
    required this.pedido,
    required this.ahora,
    required this.alTocar,
  });

  final Pedido pedido;
  final DateTime ahora;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final cancelado = pedido.estado == EstadoPedido.cancelado;
    final vence = pedido.venceEn;
    final vencido = creditoVencido(pedido, ahora);
    return InkWell(
      onTap: alTocar,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            SizedBox(
              width: 120,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '#${pedido.numero}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: ColoresPanel.primario500,
                    ),
                  ),
                  Text(
                    fechaHoraCorta(pedido.creadoEn),
                    style: const TextStyle(
                      fontSize: 12,
                      color: ColoresPanel.neutro500,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: Etiqueta(
                  estadoPedidoLegible(pedido.estado),
                  tono: tonoDeEstado(pedido.estado),
                ),
              ),
            ),
            SizedBox(
              width: 100,
              child: Text(
                pedido.totalCentimos.formatoSoles,
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: cancelado
                      ? ColoresPanel.neutro500
                      : ColoresPanel.neutro900,
                  decoration: cancelado ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
            const SizedBox(width: 16),
            SizedBox(
              width: 160,
              child: cancelado
                  ? const Text(
                      '—',
                      style: TextStyle(color: ColoresPanel.neutro500),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Etiqueta(
                          estadoPagoLegible(pedido.estadoPago),
                          tono: tonoDePago(pedido.estadoPago),
                        ),
                        if (vence != null && pedido.saldoPendienteCentimos > 0)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              vencido
                                  ? 'Venció el ${fechaDeCalendario(vence)}'
                                  : 'Vence el ${fechaDeCalendario(vence)}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: vencido
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: vencido
                                    ? ColoresPanel.peligro500
                                    : ColoresPanel.neutro500,
                              ),
                            ),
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

/// Pagos recibidos del cliente, del más nuevo al más antiguo.
class _Pagos extends ConsumerWidget {
  const _Pagos({required this.clienteId, required this.numeros});

  final String clienteId;

  /// Número de cada pedido del cliente, para nombrarlo en cada pago.
  final Map<String, int> numeros;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final consulta = ref.watch(pagosDeClienteProvider(clienteId));
    final pagos = consulta.value;

    final Widget contenido;
    if (pagos == null) {
      contenido = consulta.hasError
          ? Row(
              children: [
                const Expanded(
                  child: Text(
                    'No pudimos cargar los pagos.',
                    style: TextStyle(color: ColoresPanel.peligro500),
                  ),
                ),
                OutlinedButton(
                  onPressed: () =>
                      ref.invalidate(pagosDeClienteProvider(clienteId)),
                  child: const Text('Reintentar'),
                ),
              ],
            )
          : const SizedBox(height: 60, child: EstadoCarga());
    } else if (pagos.isEmpty) {
      contenido = const Text(
        'Aún no hay pagos registrados.',
        style: TextStyle(color: ColoresPanel.neutro500),
      );
    } else {
      contenido = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, pago) in pagos.indexed) ...[
            if (i > 0) const Divider(height: 1),
            _FilaPago(pago: pago, numero: numeros[pago.pedidoId]),
          ],
        ],
      );
    }

    return TarjetaSeccion(
      titulo: 'Pagos recibidos',
      descripcion: 'Se registran en cada pedido, desde Pedidos.',
      child: contenido,
    );
  }
}

class _FilaPago extends StatelessWidget {
  const _FilaPago({required this.pago, required this.numero});

  final Pago pago;
  final int? numero;

  @override
  Widget build(BuildContext context) {
    final anulado = pago.anuladoEn != null;
    final referencia = pago.referencia;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              fechaHoraCorta(pago.creadoEn),
              style: const TextStyle(
                fontSize: 13,
                color: ColoresPanel.neutro700,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  numero == null ? 'Pedido' : 'Pedido #$numero',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: ColoresPanel.neutro900,
                  ),
                ),
                Text(
                  [
                    metodoPagoLegible(pago.metodo),
                    if (referencia != null && referencia.isNotEmpty)
                      'ref. $referencia',
                  ].join(' · '),
                  style: const TextStyle(
                    fontSize: 12,
                    color: ColoresPanel.neutro500,
                  ),
                ),
              ],
            ),
          ),
          if (anulado) ...[
            const Etiqueta('Anulado', tono: TonoEtiqueta.peligro),
            const SizedBox(width: 12),
          ],
          SizedBox(
            width: 100,
            child: Text(
              pago.montoCentimos.formatoSoles,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: anulado ? ColoresPanel.neutro500 : ColoresPanel.exito500,
                decoration: anulado ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
