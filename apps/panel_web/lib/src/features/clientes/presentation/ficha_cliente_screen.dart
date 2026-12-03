import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/rutas.dart';
import '../../../config/tema_panel.dart';
import '../../../shared/formato.dart';
import '../../../shared/textos.dart';
import '../../../shared/widgets/avatar_iniciales.dart';
import '../../../shared/widgets/barra_degradada.dart';
import '../../../shared/widgets/estados.dart';
import '../../../shared/widgets/etiqueta.dart';
import '../../../shared/widgets/grafico_barras.dart';
import '../../../shared/widgets/pagina_panel.dart';
import '../../../shared/widgets/rejilla_indicadores.dart';
import '../../../shared/widgets/tarjeta_indicador.dart';
import '../../../shared/widgets/tarjeta_seccion.dart';
import '../../../shared/widgets/variacion.dart';
import '../../../shared/zona_horaria.dart';
import '../../pedidos/domain/flujo_pedido.dart';
import '../../pedidos/presentation/pedido_detalle.dart';
import '../../pedidos/presentation/pedidos_providers.dart';
import '../../productos/presentation/catalogo_providers.dart';
import '../domain/acceso_cliente.dart';
import '../domain/clientes_repositorio.dart';
import '../domain/cuenta_cliente.dart';
import '../domain/resumen_clientes.dart';
import 'cliente_formulario.dart';
import 'clientes_providers.dart';

/// Ficha de un cliente: cuánto y qué compra, cuánto debe, sus pedidos y
/// sus pagos. Entran el admin y el vendedor. La página se desplaza entera.
class FichaClienteScreen extends ConsumerStatefulWidget {
  const FichaClienteScreen({required this.clienteId, super.key});

  final String clienteId;

  @override
  ConsumerState<FichaClienteScreen> createState() => _FichaClienteState();
}

class _FichaClienteState extends ConsumerState<FichaClienteScreen> {
  /// Año del gráfico y de "lo que más compra"; null = el año en curso.
  int? _anio;

  void _volver() => GoRouter.maybeOf(context)?.go(AppRutas.clientes);

  void _abrirPedido(Pedido pedido) {
    ref
        .read(pedidoPorAbrirProvider.notifier)
        .abrir(pedido.id, grupo: grupoDe(pedido.estado));
    GoRouter.maybeOf(context)?.go(AppRutas.pedidos);
  }

  void _verPedidos(ClienteNegocio cliente) {
    ref.read(busquedaPorAbrirProvider.notifier).buscar(cliente.nombreNegocio);
    GoRouter.maybeOf(context)?.go(AppRutas.pedidos);
  }

  Future<void> _editar(ClienteNegocio cliente) async {
    final avisos = ScaffoldMessenger.maybeOf(context);
    final guardado = await ClienteFormulario.mostrar(context, cliente);
    if (guardado == true) {
      avisos?.showSnackBar(const SnackBar(content: Text('Cambios guardados.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final clienteId = widget.clienteId;
    final consulta = ref.watch(clientesProvider);
    final cliente = consulta.value?.where((c) => c.id == clienteId).firstOrNull;

    if (cliente == null) {
      return PaginaDeslizable(
        titulo: 'Cliente',
        alVolver: _volver,
        contenido: (_, _) => [
          SliverFillRemaining(
            hasScrollBody: false,
            child: switch (consulta) {
              AsyncValue(hasValue: true) => EstadoAviso(
                icono: Icons.person_search_outlined,
                titulo: 'No encontramos este cliente',
                mensaje:
                    'Puede que ya no exista. Vuelve a la lista de clientes.',
                accion: OutlinedButton(
                  onPressed: _volver,
                  child: const Text('Volver a Clientes'),
                ),
              ),
              AsyncValue(hasError: true) => EstadoAviso.error(
                alReintentar: () => ref.invalidate(clientesProvider),
              ),
              _ => const EstadoCarga(),
            },
          ),
        ],
      );
    }

    final ahora = ref.watch(relojProvider)();
    final personas =
        ref.watch(personasClienteProvider).value ?? const <PersonaCliente>[];
    final invitaciones =
        ref.watch(invitacionesProvider).value ?? const <Invitacion>[];
    final acceso = accesoDe(
      cliente,
      personas: personas,
      invitaciones: invitaciones,
      ahora: ahora,
    );
    final encargado = personas
        .where((p) => p.clienteNegocioId == cliente.id)
        .map((p) => p.nombre)
        .nonNulls
        .firstOrNull;
    final datos = [
      if (cliente.documento case final doc?)
        '${doc.length == 8 ? 'DNI' : 'RUC'} $doc',
      ?encargado,
      if (cliente.telefono case final tel?) 'Cel. $tel',
    ];

    // Unidad de cada producto del catálogo, para "12 botellas".
    final unidades = {
      for (final p in ref.watch(productosProvider).value ?? const <Producto>[])
        p.id: p.unidadBase,
    };
    final consultaPedidos = ref.watch(pedidosDeClienteProvider(cliente.id));
    final pedidos = consultaPedidos.value;

    return PaginaDeslizable(
      titulo: cliente.nombreNegocio,
      descripcion: datos.isEmpty ? 'Cliente' : datos.join(' · '),
      alVolver: _volver,
      antesDelTitulo: AvatarIniciales(cliente.nombreNegocio, tamano: 44),
      juntoAlTitulo: Etiqueta(
        switch (acceso) {
          AccesoCliente.conAcceso => 'Ya entra',
          AccesoCliente.invitado => 'Invitado',
          AccesoCliente.sinAcceso => 'Sin invitar',
          AccesoCliente.inactivo => 'Inactivo',
        },
        tono: switch (acceso) {
          AccesoCliente.conAcceso => TonoEtiqueta.exito,
          AccesoCliente.invitado => TonoEtiqueta.aviso,
          AccesoCliente.sinAcceso => TonoEtiqueta.neutro,
          AccesoCliente.inactivo => TonoEtiqueta.peligro,
        },
      ),
      acciones: [
        OutlinedButton.icon(
          onPressed: () => _editar(cliente),
          icon: const Icon(Icons.edit_outlined, size: 18),
          label: const Text('Editar'),
        ),
        FilledButton.icon(
          onPressed: () => _verPedidos(cliente),
          icon: const Icon(Icons.receipt_long_outlined, size: 18),
          label: const Text('Ver pedidos'),
        ),
      ],
      contenido: (context, ancho) {
        if (pedidos == null) {
          return [
            SliverFillRemaining(
              hasScrollBody: false,
              child: consultaPedidos.hasError
                  ? EstadoAviso.error(
                      alReintentar: () =>
                          ref.invalidate(pedidosDeClienteProvider(cliente.id)),
                    )
                  : const EstadoCarga(),
            ),
          ];
        }
        final cuenta = cuentaDe(cliente, pedidos, ahora);
        final historial = historialDe(pedidos, ahora);
        final anios = aniosConCompras(pedidos, ahora);
        final anio = anios.contains(_anio) ? _anio! : historial.anio;
        final angosto = ancho < 600;
        final hueco = angosto ? 12.0 : 16.0;
        final margen = angosto ? 16.0 : 24.0;

        final grafico = TarjetaSeccion(
          titulo: 'Compras por mes',
          margen: margen,
          accion: anios.length < 2
              ? Text(
                  '$anio',
                  style: const TextStyle(color: ColoresPanel.neutro500),
                )
              : DropdownButton<int>(
                  value: anio,
                  isDense: true,
                  underline: const SizedBox.shrink(),
                  borderRadius: BorderRadius.circular(12),
                  items: [
                    for (final a in anios)
                      DropdownMenuItem(value: a, child: Text('$a')),
                  ],
                  onChanged: (valor) => setState(() => _anio = valor),
                ),
          child: _GraficoMeses(
            meses: comprasPorMes(pedidos, anio),
            anio: anio,
            ahora: ahora,
          ),
        );
        final productos = TarjetaSeccion(
          titulo: 'Lo que más compra en $anio',
          margen: margen,
          child: _MasComprados(
            productos: loQueMasCompra(pedidos, anio),
            unidades: unidades,
          ),
        );

        return [
          SliverToBoxAdapter(
            child: _Indicadores(
              historial: historial,
              ancho: ancho,
              ahora: ahora,
              alAbrirUltimo: historial.ultimo == null
                  ? null
                  : () => _abrirPedido(historial.ultimo!),
            ),
          ),
          SliverToBoxAdapter(child: SizedBox(height: hueco)),
          SliverToBoxAdapter(
            child: ancho >= 900
                ? IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(flex: 3, child: grafico),
                        SizedBox(width: hueco),
                        Expanded(flex: 2, child: productos),
                      ],
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      grafico,
                      SizedBox(height: hueco),
                      productos,
                    ],
                  ),
          ),
          SliverToBoxAdapter(child: SizedBox(height: hueco)),
          SliverToBoxAdapter(
            child: _Cobro(
              cliente: cliente,
              cuenta: cuenta,
              ancho: ancho,
              hueco: hueco,
              margen: margen,
            ),
          ),
          SliverToBoxAdapter(child: SizedBox(height: hueco)),
          SliverToBoxAdapter(
            child: _Pedidos(
              pedidos: pedidos,
              ahora: ahora,
              margen: margen,
              alAbrir: _abrirPedido,
            ),
          ),
          SliverToBoxAdapter(child: SizedBox(height: hueco)),
          SliverToBoxAdapter(
            child: _Pagos(
              clienteId: cliente.id,
              margen: margen,
              numeros: {for (final p in pedidos) p.id: p.numero},
            ),
          ),
        ];
      },
    );
  }
}

/// Cuánto y cada cuánto compra, comparado con el año anterior.
class _Indicadores extends StatelessWidget {
  const _Indicadores({
    required this.historial,
    required this.ancho,
    required this.ahora,
    required this.alAbrirUltimo,
  });

  final HistorialCliente historial;
  final double ancho;
  final DateTime ahora;
  final VoidCallback? alAbrirUltimo;

  @override
  Widget build(BuildContext context) {
    final h = historial;
    final anterior = h.anio - 1;
    final variacion = variacionPorcentual(
      h.comprasAnioCentimos,
      h.comprasAnioAnteriorCentimos,
    );
    final ticket = h.ticketCentimos;
    final ticketAnterior = h.ticketAnteriorCentimos;
    final cada = h.diasEntrePedidos;
    final ultimo = h.ultimo;

    return RejillaIndicadores(
      ancho: ancho,
      tarjetas: [
        TarjetaIndicador(
          etiqueta: 'Compras en ${h.anio}',
          valor: h.comprasAnioCentimos.formatoSoles,
          icono: Icons.trending_up_rounded,
          detalle: variacion == null
              ? Text(
                  h.pedidosAnio == 0
                      ? 'Aún no compra este año.'
                      : 'Sin compras en $anterior para comparar.',
                )
              : Variacion(
                  sube: variacion >= 0,
                  texto: '${variacion.abs()}% vs $anterior',
                ),
        ),
        TarjetaIndicador(
          etiqueta: 'Pedidos en ${h.anio}',
          valor: '${h.pedidosAnio}',
          icono: Icons.receipt_long_outlined,
          detalle: Text(
            cada == null
                ? 'Sin contar los cancelados.'
                : cada == 1
                ? '1 cada día aprox.'
                : '1 cada $cada días aprox.',
          ),
        ),
        TarjetaIndicador(
          etiqueta: 'Ticket promedio',
          valor: ticket == null ? '—' : ticket.formatoSoles,
          icono: Icons.sell_outlined,
          detalle: ticket == null || ticketAnterior == null
              ? const Text('Por pedido, este año.')
              : Variacion(
                  sube: ticket >= ticketAnterior,
                  texto:
                      '${(ticket - ticketAnterior).abs().formatoSoles} '
                      'vs $anterior',
                ),
        ),
        TarjetaIndicador(
          etiqueta: 'Último pedido',
          valor: ultimo == null ? '—' : haceCuanto(ultimo.creadoEn, ahora),
          icono: Icons.schedule_rounded,
          tono: TonoEtiqueta.aviso,
          alTocar: alAbrirUltimo,
          detalle: Text(
            ultimo == null
                ? 'Sin compras todavía.'
                : '#${ultimo.numero} · ${estadoPedidoLegible(ultimo.estado)}',
          ),
        ),
      ],
    );
  }
}

const _mesesCortos = [
  'Ene',
  'Feb',
  'Mar',
  'Abr',
  'May',
  'Jun',
  'Jul',
  'Ago',
  'Set',
  'Oct',
  'Nov',
  'Dic',
];

/// Compras de cada mes del año elegido.
class _GraficoMeses extends StatelessWidget {
  const _GraficoMeses({
    required this.meses,
    required this.anio,
    required this.ahora,
  });

  /// Céntimos de enero a diciembre.
  final List<int> meses;
  final int anio;
  final DateTime ahora;

  @override
  Widget build(BuildContext context) {
    if (meses.every((m) => m == 0)) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text(
          'Sin compras en $anio.',
          style: const TextStyle(color: ColoresPanel.neutro500),
        ),
      );
    }
    final hoy = horaDistribuidor(ahora);
    return GraficoBarras(
      barras: [
        for (final (i, centimos) in meses.indexed)
          BarraGrafico(
            rotulo: _mesesCortos[i],
            valor: centimos,
            valorLegible: centimos.formatoSoles,
            descripcion: '${nombreMes(i + 1)} $anio: ${centimos.formatoSoles}',
            destacada: anio == hoy.year && i + 1 == hoy.month,
          ),
      ],
    );
  }
}

/// Los productos en que más gasta, con una barra proporcional al primero.
class _MasComprados extends StatelessWidget {
  const _MasComprados({required this.productos, required this.unidades});

  final List<ProductoComprado> productos;

  /// Unidad base de cada producto del catálogo ("botella", "kg").
  final Map<String, String> unidades;

  @override
  Widget build(BuildContext context) {
    final paleta = PaletaPanel.de(context);
    if (productos.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Text(
          'Aún no hay compras que mostrar.',
          style: TextStyle(color: ColoresPanel.neutro500),
        ),
      );
    }
    final mayor = productos.first.centimos;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, p) in productos.indexed) ...[
          if (i > 0) const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  p.nombre,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: ColoresPanel.neutro900,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                p.centimos.formatoSoles,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: ColoresPanel.neutro900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            cantidadConUnidad(p.unidades, unidades[p.productoId] ?? 'unidad'),
            style: const TextStyle(fontSize: 12, color: ColoresPanel.neutro500),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            // La barra repite el monto que ya está escrito.
            child: ExcludeSemantics(
              child: LinearProgressIndicator(
                value: mayor <= 0 ? 0 : p.centimos / mayor,
                minHeight: 6,
                color: paleta.primario500,
                backgroundColor: ColoresPanel.neutro100,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Lo que debe, su crédito y dónde se le entrega.
class _Cobro extends StatelessWidget {
  const _Cobro({
    required this.cliente,
    required this.cuenta,
    required this.ancho,
    required this.hueco,
    required this.margen,
  });

  final ClienteNegocio cliente;
  final CuentaCliente cuenta;
  final double ancho;
  final double hueco;
  final double margen;

  @override
  Widget build(BuildContext context) {
    final paleta = PaletaPanel.de(context);
    final deuda = cuenta.deuda;
    final credito = cuenta.credito;
    final compacta = ancho < 600;

    final porCobrar = TarjetaIndicador(
      etiqueta: 'Por cobrar',
      valor: deuda.porCobrarCentimos.formatoSoles,
      icono: Icons.payments_outlined,
      tono: deuda.tieneVencido ? TonoEtiqueta.peligro : TonoEtiqueta.info,
      compacta: compacta,
      detalle: deuda.tieneVencido
          ? Text(
              'Vencido ${deuda.vencidoCentimos.formatoSoles}.',
              style: const TextStyle(
                color: ColoresPanel.peligro500,
                fontWeight: FontWeight.w600,
              ),
            )
          : Text(deuda.tieneDeuda ? 'Nada vencido.' : 'Todo cobrado.'),
    );
    final pago = credito == null
        ? TarjetaIndicador(
            etiqueta: 'Forma de pago',
            valor: 'Contado',
            icono: Icons.credit_card_off_outlined,
            tono: TonoEtiqueta.neutro,
            compacta: compacta,
            detalle: const Text('No tiene crédito.'),
          )
        : TarjetaIndicador(
            etiqueta: 'Crédito disponible',
            valor: credito.disponibleCentimos.formatoSoles,
            icono: Icons.account_balance_wallet_outlined,
            tono: credito.disponibleCentimos == 0
                ? TonoEtiqueta.aviso
                : TonoEtiqueta.exito,
            compacta: compacta,
            detalle: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BarraDegradada(
                  valor: credito.proporcionUsada,
                  etiqueta:
                      'Crédito usado: ${credito.usadoCentimos.formatoSoles} '
                      'de ${credito.limiteCentimos.formatoSoles}',
                  color: credito.disponibleCentimos == 0
                      ? ColoresPanel.aviso500
                      : paleta.primario500,
                ),
                const SizedBox(height: 6),
                Text(
                  'Usó ${credito.usadoCentimos.formatoSoles} de '
                  '${credito.limiteCentimos.formatoSoles} · paga en '
                  '${credito.plazoDias == 1 ? '1 día' : '${credito.plazoDias} días'}.',
                ),
              ],
            ),
          );

    final entrega = _Entrega(cliente: cliente, margen: compacta ? 16 : 20);

    final dinero = IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: porCobrar),
          SizedBox(width: hueco),
          Expanded(child: pago),
        ],
      ),
    );
    if (ancho < 960) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          dinero,
          SizedBox(height: hueco),
          entrega,
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: dinero),
          SizedBox(width: hueco),
          Expanded(child: entrega),
        ],
      ),
    );
  }
}

/// Dónde se le entrega: la dirección del negocio y, debajo, las otras que
/// el cliente registró en la app. El panel solo las muestra.
class _Entrega extends ConsumerWidget {
  const _Entrega({required this.cliente, required this.margen});

  final ClienteNegocio cliente;
  final double margen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final direccion = cliente.direccion;
    final referencia = cliente.referencia;
    final consulta = ref.watch(direccionesDeClienteProvider(cliente.id));
    final otras = consulta.value ?? const <DireccionEntrega>[];
    final sinNegocio = direccion == null && referencia == null;

    return TarjetaSeccion(
      titulo: 'Entrega',
      margen: margen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!sinNegocio)
            Wrap(
              spacing: 40,
              runSpacing: 12,
              children: [
                if (direccion != null)
                  DatoFijo(etiqueta: 'Dirección', valor: direccion),
                if (referencia != null)
                  DatoFijo(etiqueta: 'Referencia', valor: referencia),
              ],
            )
          else if (otras.isEmpty)
            const Text(
              'Sin dirección registrada.',
              style: TextStyle(color: ColoresPanel.neutro500),
            ),
          if (consulta.hasError && otras.isEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4,
              children: [
                const Text(
                  'No pudimos leer sus otras direcciones.',
                  style: TextStyle(color: ColoresPanel.neutro500),
                ),
                TextButton(
                  onPressed: () =>
                      ref.invalidate(direccionesDeClienteProvider(cliente.id)),
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          ],
          if (otras.isNotEmpty) ...[
            if (!sinNegocio) ...[
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 16),
            ],
            Text(
              'Otras direcciones (${otras.length})',
              style: const TextStyle(
                fontSize: 12,
                color: ColoresPanel.neutro500,
              ),
            ),
            for (final otra in otras)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: _OtraDireccion(direccion: otra),
              ),
          ],
        ],
      ),
    );
  }
}

/// Una dirección adicional: su nombre corto, la dirección y la referencia.
class _OtraDireccion extends StatelessWidget {
  const _OtraDireccion({required this.direccion});

  final DireccionEntrega direccion;

  @override
  Widget build(BuildContext context) {
    final referencia = direccion.referencia;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: Icon(
            Icons.place_outlined,
            size: 18,
            color: ColoresPanel.neutro500,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                direccion.etiqueta,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: ColoresPanel.neutro900,
                ),
              ),
              const SizedBox(height: 2),
              SelectableText(
                direccion.direccion,
                style: const TextStyle(
                  fontSize: 14,
                  color: ColoresPanel.neutro900,
                ),
              ),
              if (referencia != null) ...[
                const SizedBox(height: 2),
                Text(
                  'Ref.: $referencia',
                  style: const TextStyle(
                    fontSize: 13,
                    color: ColoresPanel.neutro500,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Pedidos del cliente, del más nuevo al más antiguo, de 20 en 20.
class _Pedidos extends StatefulWidget {
  const _Pedidos({
    required this.pedidos,
    required this.ahora,
    required this.margen,
    required this.alAbrir,
  });

  final List<Pedido> pedidos;
  final DateTime ahora;
  final double margen;
  final void Function(Pedido pedido) alAbrir;

  @override
  State<_Pedidos> createState() => _PedidosState();
}

class _PedidosState extends State<_Pedidos> {
  static const _tanda = 20;
  int _visibles = _tanda;

  @override
  Widget build(BuildContext context) {
    final pedidos = widget.pedidos;
    final visibles = pedidos.take(_visibles).toList();
    return TarjetaSeccion(
      titulo: pedidos.length == 1 ? '1 pedido' : '${pedidos.length} pedidos',
      margen: widget.margen,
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
                    alTocar: () => widget.alAbrir(pedido),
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
    final paleta = PaletaPanel.de(context);
    final cancelado = pedido.estado == EstadoPedido.cancelado;
    final vence = pedido.venceEn;
    final vencido = creditoVencido(pedido, ahora);

    final numero = Text(
      '#${pedido.numero}',
      style: TextStyle(
        fontWeight: FontWeight.w700,
        color: paleta.primarioTexto,
      ),
    );
    final fecha = Text(
      fechaHoraCorta(pedido.creadoEn),
      style: const TextStyle(fontSize: 12, color: ColoresPanel.neutro500),
    );
    final estado = Etiqueta(
      estadoPedidoLegible(pedido.estado),
      tono: tonoDeEstado(pedido.estado),
    );
    final total = Text(
      pedido.totalCentimos.formatoSoles,
      textAlign: TextAlign.right,
      style: TextStyle(
        fontWeight: FontWeight.w600,
        color: cancelado ? ColoresPanel.neutro500 : ColoresPanel.neutro900,
        decoration: cancelado ? TextDecoration.lineThrough : null,
      ),
    );
    final cobro = cancelado
        ? null
        : Etiqueta(
            estadoPagoLegible(pedido.estadoPago),
            tono: tonoDePago(pedido.estadoPago),
          );
    final vencimiento =
        cancelado || vence == null || pedido.saldoPendienteCentimos <= 0
        ? null
        : Text(
            vencido
                ? 'Venció el ${fechaDeCalendario(vence)}'
                : 'Vence el ${fechaDeCalendario(vence)}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: vencido ? FontWeight.w600 : FontWeight.w400,
              color: vencido ? ColoresPanel.peligro500 : ColoresPanel.neutro500,
            ),
          );

    return InkWell(
      onTap: alTocar,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: LayoutBuilder(
          builder: (context, limites) {
            // En celular, en dos renglones para que nada se corte.
            if (limites.maxWidth < 520) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      numero,
                      const SizedBox(width: 8),
                      Expanded(child: fecha),
                      total,
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [estado, ?cobro, ?vencimiento],
                  ),
                ],
              );
            }
            return Row(
              children: [
                SizedBox(
                  width: 120,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [numero, fecha],
                  ),
                ),
                Expanded(
                  child: Align(alignment: Alignment.centerLeft, child: estado),
                ),
                SizedBox(width: 100, child: total),
                const SizedBox(width: 16),
                SizedBox(
                  width: 160,
                  child: cobro == null
                      ? const Text(
                          '—',
                          style: TextStyle(color: ColoresPanel.neutro500),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            cobro,
                            if (vencimiento != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: vencimiento,
                              ),
                          ],
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Pagos recibidos del cliente, del más nuevo al más antiguo.
class _Pagos extends ConsumerWidget {
  const _Pagos({
    required this.clienteId,
    required this.numeros,
    required this.margen,
  });

  final String clienteId;

  /// Número de cada pedido del cliente, para nombrarlo en cada pago.
  final Map<String, int> numeros;
  final double margen;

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
      margen: margen,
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
    final detalle = [
      metodoPagoLegible(pago.metodo),
      if (referencia != null && referencia.isNotEmpty) 'ref. $referencia',
    ].join(' · ');

    final pedido = Text(
      numero == null ? 'Pedido' : 'Pedido #$numero',
      style: const TextStyle(
        fontWeight: FontWeight.w600,
        color: ColoresPanel.neutro900,
      ),
    );
    final monto = Text(
      pago.montoCentimos.formatoSoles,
      textAlign: TextAlign.right,
      style: TextStyle(
        fontWeight: FontWeight.w600,
        color: anulado ? ColoresPanel.neutro500 : ColoresPanel.exito500,
        decoration: anulado ? TextDecoration.lineThrough : null,
      ),
    );
    const chico = TextStyle(fontSize: 12, color: ColoresPanel.neutro500);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      child: LayoutBuilder(
        builder: (context, limites) {
          if (limites.maxWidth < 520) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: pedido),
                    if (anulado) ...[
                      const Etiqueta('Anulado', tono: TonoEtiqueta.peligro),
                      const SizedBox(width: 8),
                    ],
                    monto,
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${fechaHoraCorta(pago.creadoEn)} · $detalle',
                  style: chico,
                ),
              ],
            );
          }
          return Row(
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
                    pedido,
                    Text(detalle, style: chico),
                  ],
                ),
              ),
              if (anulado) ...[
                const Etiqueta('Anulado', tono: TonoEtiqueta.peligro),
                const SizedBox(width: 12),
              ],
              SizedBox(width: 100, child: monto),
            ],
          );
        },
      ),
    );
  }
}
