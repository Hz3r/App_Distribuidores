import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/tema_panel.dart';
import '../../../shared/formato.dart';
import '../../../shared/textos.dart';
import '../../../shared/widgets/avatar_iniciales.dart';
import '../../../shared/widgets/estados.dart';
import '../../../shared/widgets/etiqueta.dart';
import '../../../shared/widgets/pagina_panel.dart';
import '../../../shared/widgets/pastillas_filtro.dart';
import '../../../shared/widgets/tabla_panel.dart';
import '../../../shared/widgets/tarjeta_fila.dart';
import '../../clientes/presentation/clientes_providers.dart';
import '../domain/comprobantes.dart';
import '../domain/flujo_pedido.dart';
import '../domain/pedidos_en_vivo.dart';
import 'comprobantes_pago.dart';
import 'nuevo_pedido_dialogo.dart';
import 'pedido_detalle.dart';
import 'pedidos_providers.dart';

/// Pedidos del distribuidor, por etapa: confirmar, despachar, entregar y
/// cobrar. Se actualiza solo cuando entra o cambia un pedido.
class PedidosScreen extends ConsumerStatefulWidget {
  const PedidosScreen({super.key});

  @override
  ConsumerState<PedidosScreen> createState() => _PedidosScreenState();
}

class _PedidosScreenState extends ConsumerState<PedidosScreen> {
  /// Desde este ancho el detalle va al lado de la lista; por debajo (un
  /// celular o una tablet), la página se desplaza entera y el pedido se
  /// abre encima.
  static const _anchoConDetalle = 760.0;

  /// En la página angosta, desde este ancho la lista es una tabla; por
  /// debajo, tarjetas.
  static const _anchoTabla = 640.0;

  /// Cuánto tarda el panel en entrar o salir.
  static const _animacionPanel = Duration(milliseconds: 250);

  /// Espera tras la última tecla antes de buscar en la base de datos.
  static const _esperaBusqueda = Duration(milliseconds: 350);

  final _busqueda = TextEditingController();
  Timer? _temporizador;

  /// Lo que se está buscando de verdad (lo escrito, tras la espera).
  String _buscado = '';
  GrupoPedidos _grupo = GrupoPedidos.porConfirmar;
  String? _seleccionadoId;

  /// En pantallas anchas, si se ve el panel de la derecha. Empieza abierto
  /// (vacío, invitando a elegir). La flecha lo desliza fuera para que la
  /// lista use todo el ancho; vuelve con la flecha o al tocar un pedido.
  bool _panelAbierto = true;

  @override
  void initState() {
    super.initState();
    // Si se llegó desde el aviso de un pedido nuevo, se abre ese pedido.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final pedido = ref.read(pedidoPorAbrirProvider.notifier).tomar();
      if (pedido != null) _mostrar(pedido.id, pedido.grupo);
      // O desde la ficha de un cliente, para ver sus pedidos.
      final texto = ref.read(busquedaPorAbrirProvider.notifier).tomar();
      if (texto != null) _buscarAhora(texto);
    });
  }

  /// Busca [texto] de inmediato, sin esperar a que se termine de escribir.
  void _buscarAhora(String texto) {
    _temporizador?.cancel();
    _busqueda.text = texto;
    setState(() => _buscado = texto.trim());
  }

  @override
  void dispose() {
    _temporizador?.cancel();
    _busqueda.dispose();
    super.dispose();
  }

  void _alEscribir(String texto) {
    setState(() {});
    _temporizador?.cancel();
    _temporizador = Timer(_esperaBusqueda, () {
      if (mounted) setState(() => _buscado = texto.trim());
    });
  }

  void _quitarBusqueda() {
    _temporizador?.cancel();
    _busqueda.clear();
    setState(() => _buscado = '');
  }

  /// Lleva a la etapa [grupo], sin búsqueda, con [pedidoId] abierto.
  void _mostrar(
    String pedidoId, [
    GrupoPedidos grupo = GrupoPedidos.porConfirmar,
  ]) {
    _temporizador?.cancel();
    _busqueda.clear();
    setState(() {
      _buscado = '';
      _grupo = grupo;
      _seleccionadoId = pedidoId;
      _panelAbierto = true;
    });
  }

  Future<void> _nuevoPedido() async {
    final avisos = ScaffoldMessenger.maybeOf(context);
    final id = await NuevoPedidoDialogo.mostrar(context);
    if (id == null || !mounted) return;
    _mostrar(id);
    avisos?.showSnackBar(const SnackBar(content: Text('Pedido registrado.')));
  }

  /// Abre el pedido del comprobante que se eligió revisar, en su etapa.
  void _revisar(ComprobantePorRevisar elegido, {required bool alLado}) {
    final pedidoId = elegido.comprobante.pedidoId;
    _mostrar(pedidoId, grupoDe(elegido.estadoPedido));
    if (!alLado) _abrir(pedidoId, alLado: false);
  }

  void _abrir(String pedidoId, {required bool alLado}) {
    setState(() {
      _seleccionadoId = pedidoId;
      _panelAbierto = true;
    });
    if (alLado) return;
    // En celular el pedido ocupa la pantalla; en tablet, una ventana.
    final pantallaCompleta = MediaQuery.sizeOf(context).width < 600;
    showDialog<void>(
      context: context,
      builder: (contexto) {
        final detalle = PedidoDetalle(
          pedidoId: pedidoId,
          alCerrar: () => Navigator.of(contexto).pop(),
        );
        if (pantallaCompleta) {
          return Dialog.fullscreen(
            backgroundColor: ColoresPanel.blanco,
            child: SafeArea(child: detalle),
          );
        }
        return Dialog(
          insetPadding: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520, maxHeight: 720),
            child: detalle,
          ),
        );
      },
    );
  }

  /// Cierra el pedido abierto; el panel sigue, invitando a elegir otro.
  void _cerrarPedido() => setState(() => _seleccionadoId = null);

  /// Desliza el panel de la derecha fuera de la vista, o lo trae de vuelta.
  void _alternarPanel() => setState(() => _panelAbierto = !_panelAbierto);

  @override
  Widget build(BuildContext context) {
    // Pedido abierto desde el aviso mientras ya se estaba en esta pantalla.
    ref.listen(pedidoPorAbrirProvider, (_, pedido) {
      if (pedido == null) return;
      ref.read(pedidoPorAbrirProvider.notifier).tomar();
      _mostrar(pedido.id, pedido.grupo);
    });
    ref.listen(busquedaPorAbrirProvider, (_, texto) {
      if (texto == null) return;
      ref.read(busquedaPorAbrirProvider.notifier).tomar();
      _buscarAhora(texto);
    });

    final conteo = ref.watch(conteoPedidosProvider);
    final clientes =
        ref.watch(clientesProvider).value ?? const <ClienteNegocio>[];
    final cuentas = conteo.value;
    final total = cuentas?.values.fold<int>(0, (a, b) => a + b);

    final Widget cuerpo;
    if (cuentas == null) {
      cuerpo = conteo.hasError
          ? EstadoAviso.error(
              alReintentar: () => ref.read(accionesPedidosProvider).refrescar(),
            )
          : const EstadoCarga();
    } else if (total == 0) {
      cuerpo = EstadoAviso(
        icono: Icons.receipt_long_outlined,
        titulo: 'Aún no tienes pedidos',
        mensaje:
            'Aquí aparecen los pedidos que hacen tus clientes desde la app. '
            'También puedes registrar uno que te pidan por teléfono.',
        accion: FilledButton.icon(
          onPressed: _nuevoPedido,
          icon: const Icon(Icons.add),
          label: const Text('Nuevo pedido'),
        ),
      );
    } else {
      cuerpo = _contenido(cuentas, {
        for (final c in clientes) c.id: c.nombreNegocio,
      });
    }

    final nuevoPedido = total != null && total > 0
        ? FilledButton.icon(
            onPressed: _nuevoPedido,
            icon: const Icon(Icons.add),
            label: const Text('Nuevo pedido'),
          )
        : null;
    final actualizar = IconButton(
      tooltip: 'Actualizar la lista de pedidos',
      onPressed: () => ref.read(accionesPedidosProvider).refrescar(),
      icon: const Icon(Icons.refresh_rounded),
    );
    // La lista de la etapa se pide aquí (no dentro de un LayoutBuilder) para
    // que la pantalla se entere cuando cambia.
    final consultaLista = cuentas == null || total == 0
        ? null
        : ref.watch(paginasPedidosProvider(_grupo, _buscado));

    return LayoutBuilder(
      builder: (context, limites) {
        final util = limites.maxWidth - margenDePagina(limites.maxWidth) * 2;
        if (util >= _anchoConDetalle) {
          return PaginaPanel(
            titulo: 'Pedidos',
            descripcion:
                'Confirma, despacha y cobra los pedidos de tus clientes.',
            acciones: [const _IndicadorEnVivo(), actualizar, ?nuevoPedido],
            child: cuerpo,
          );
        }
        return RefreshIndicator(
          onRefresh: () async => ref.read(accionesPedidosProvider).refrescar(),
          child: PaginaDeslizable(
            titulo: 'Pedidos',
            juntoAlTitulo: const _IndicadorEnVivo(),
            descripcion: util < 600
                ? null
                : 'Confirma, despacha y cobra los pedidos de tus clientes.',
            iconos: [actualizar],
            acciones: [?nuevoPedido],
            contenido: (context, ancho) {
              if (cuentas == null || total == 0 || consultaLista == null) {
                return [
                  SliverFillRemaining(hasScrollBody: false, child: cuerpo),
                ];
              }
              return _angosta(
                cuentas,
                {for (final c in clientes) c.id: c.nombreNegocio},
                consultaLista,
                enTabla: ancho >= _anchoTabla,
              );
            },
          ),
        );
      },
    );
  }

  Widget _buscador() => TextField(
    controller: _busqueda,
    onChanged: _alEscribir,
    decoration: InputDecoration(
      hintText: 'Buscar por n.º o cliente',
      prefixIcon: const Icon(Icons.search),
      isDense: true,
      suffixIcon: _busqueda.text.isEmpty
          ? null
          : IconButton(
              tooltip: 'Quitar búsqueda',
              onPressed: _quitarBusqueda,
              icon: const Icon(Icons.close_rounded, size: 18),
            ),
    ),
  );

  Widget _etapas(Map<GrupoPedidos, int> cuentas, {bool enUnaFila = false}) =>
      PastillasFiltro(
        enUnaFila: enUnaFila,
        pastillas: [
          for (final grupo in GrupoPedidos.values)
            PastillaFiltro(
              texto: '${nombreGrupo(grupo)} (${cuentas[grupo] ?? 0})',
              seleccionada: _grupo == grupo,
              // El pedido abierto se mantiene al pasar de etapa: así se
              // puede revisar otra lista sin perderlo de vista.
              alTocar: () => setState(() => _grupo = grupo),
            ),
        ],
      );

  /// La página que se desplaza entera (celular y tablet): buscador, etapas
  /// en una fila y los pedidos como tarjetas o, si hay ancho, como tabla.
  List<Widget> _angosta(
    Map<GrupoPedidos, int> cuentas,
    Map<String, String> nombreCliente,
    AsyncValue<ListaPedidos> consulta, {
    required bool enTabla,
  }) {
    final lista = consulta.value;
    final Widget? aviso;
    if (lista == null) {
      aviso = consulta.hasError
          ? EstadoAviso.error(
              alReintentar: () =>
                  ref.invalidate(paginasPedidosProvider(_grupo, _buscado)),
            )
          : const EstadoCarga();
    } else if (lista.pedidos.isEmpty) {
      aviso = _vacio();
    } else {
      aviso = null;
    }

    return [
      SliverToBoxAdapter(
        child: AvisoComprobantes(
          alRevisar: (elegido) => _revisar(elegido, alLado: false),
        ),
      ),
      SliverToBoxAdapter(child: _buscador()),
      const SliverToBoxAdapter(child: SizedBox(height: 12)),
      SliverToBoxAdapter(child: _etapas(cuentas, enUnaFila: !enTabla)),
      const SliverToBoxAdapter(child: SizedBox(height: 16)),
      if (lista == null || aviso != null)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 48),
            child: aviso,
          ),
        )
      else if (enTabla)
        _tablaSliver(lista.pedidos, nombreCliente)
      else
        SliverList.separated(
          itemCount: lista.pedidos.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, indice) {
            final pedido = lista.pedidos[indice];
            return _TarjetaPedido(
              pedido: pedido,
              cliente: nombreCliente[pedido.clienteId] ?? 'Cliente',
              alTocar: () => _abrir(pedido.id, alLado: false),
            );
          },
        ),
      if (lista != null && (lista.hayMas || lista.falloAlCargarMas))
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Center(
              child: _CargarMas(lista: lista, alTocar: _cargarMas),
            ),
          ),
        ),
    ];
  }

  Widget _contenido(
    Map<GrupoPedidos, int> cuentas,
    Map<String, String> nombreCliente,
  ) {
    final consulta = ref.watch(paginasPedidosProvider(_grupo, _buscado));
    final lista = consulta.value;

    return LayoutBuilder(
      builder: (context, limites) {
        final alLado = limites.maxWidth >= _anchoConDetalle;
        final anchoPanel = limites.maxWidth >= 1100 ? 400.0 : 340.0;
        final verPanel = alLado && _panelAbierto;

        final Widget izquierda;
        if (lista == null) {
          izquierda = consulta.hasError
              ? EstadoAviso.error(
                  alReintentar: () =>
                      ref.invalidate(paginasPedidosProvider(_grupo, _buscado)),
                )
              : const EstadoCarga();
        } else if (lista.pedidos.isEmpty) {
          izquierda = _vacio();
        } else {
          izquierda = _lista(lista, nombreCliente, alLado: alLado);
        }

        final filtros = Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(width: 240, child: _buscador()),
            _etapas(cuentas),
          ],
        );

        final seleccionadoId = _seleccionadoId;
        final panel = Material(
          color: ColoresPanel.blanco,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: ColoresPanel.neutro200),
          ),
          child: seleccionadoId == null
              ? const EstadoAviso(
                  icono: Icons.touch_app_outlined,
                  titulo: 'Elige un pedido',
                  mensaje:
                      'Toca un pedido de la lista para ver sus productos y '
                      'atenderlo.',
                )
              : PedidoDetalle(
                  key: ValueKey(seleccionadoId),
                  pedidoId: seleccionadoId,
                  alCerrar: _cerrarPedido,
                ),
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AvisoComprobantes(
              alRevisar: (elegido) => _revisar(elegido, alLado: alLado),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: filtros),
                if (alLado)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: IconButton(
                      tooltip: _panelAbierto
                          ? 'Ocultar el panel del pedido'
                          : 'Mostrar el panel del pedido',
                      onPressed: _alternarPanel,
                      icon: Icon(
                        _panelAbierto
                            ? Icons.keyboard_double_arrow_right_rounded
                            : Icons.keyboard_double_arrow_left_rounded,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: !alLado
                  ? izquierda
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: izquierda),
                        // El panel se desliza: su ancho va a cero y lo que
                        // sobra queda recortado mientras sale.
                        AnimatedContainer(
                          duration: _animacionPanel,
                          curve: Curves.easeInOut,
                          width: verPanel ? anchoPanel + 16 : 0,
                          child: ClipRect(
                            child: OverflowBox(
                              alignment: Alignment.centerLeft,
                              minWidth: anchoPanel + 16,
                              maxWidth: anchoPanel + 16,
                              child: Padding(
                                padding: const EdgeInsets.only(left: 16),
                                // Fuera de la vista no se lee ni se enfoca.
                                child: ExcludeFocus(
                                  excluding: !verPanel,
                                  child: ExcludeSemantics(
                                    excluding: !verPanel,
                                    child: panel,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _vacio() {
    final buscando = _busqueda.text.trim().isNotEmpty;
    return EstadoAviso(
      icono: buscando ? Icons.search_off_rounded : Icons.inbox_outlined,
      titulo: buscando
          ? 'Ningún pedido coincide'
          : 'No hay pedidos ${nombreGrupo(_grupo).toLowerCase()}',
      mensaje: buscando
          ? 'Busca el número exacto del pedido o parte del nombre del '
                'cliente, o mira en otra etapa.'
          : 'Cuando haya alguno en esta etapa, aparece aquí.',
      accion: buscando
          ? OutlinedButton(
              onPressed: _quitarBusqueda,
              child: const Text('Quitar búsqueda'),
            )
          : null,
    );
  }

  Widget _lista(
    ListaPedidos lista,
    Map<String, String> nombreCliente, {
    required bool alLado,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: _tabla(lista.pedidos, nombreCliente, alLado: alLado)),
        if (lista.hayMas || lista.falloAlCargarMas)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Center(
              child: _CargarMas(lista: lista, alTocar: _cargarMas),
            ),
          ),
      ],
    );
  }

  void _cargarMas() {
    ref.read(paginasPedidosProvider(_grupo, _buscado).notifier).cargarMas();
  }

  Widget _tabla(
    List<Pedido> pedidos,
    Map<String, String> nombreCliente, {
    required bool alLado,
  }) {
    final seleccion = pedidos.indexWhere((p) => p.id == _seleccionadoId);
    return TablaPanel(
      columnas: _columnas,
      cantidadFilas: pedidos.length,
      filaSeleccionada: seleccion < 0 ? null : seleccion,
      alTocarFila: (indice) => _abrir(pedidos[indice].id, alLado: alLado),
      celdasDeFila: (context, indice) =>
          _celdas(pedidos[indice], nombreCliente),
    );
  }

  /// La misma tabla para la página que se desplaza entera (tablet).
  Widget _tablaSliver(List<Pedido> pedidos, Map<String, String> nombreCliente) {
    return SliverTablaPanel(
      columnas: _columnas,
      cantidadFilas: pedidos.length,
      alTocarFila: (indice) => _abrir(pedidos[indice].id, alLado: false),
      celdasDeFila: (context, indice) =>
          _celdas(pedidos[indice], nombreCliente),
    );
  }

  static const _columnas = [
    ColumnaTabla('Pedido', ancho: 110),
    ColumnaTabla('Cliente', flex: 3),
    ColumnaTabla('Total', ancho: 96, aLaDerecha: true),
    ColumnaTabla('Cobro', ancho: 104),
  ];

  List<Widget> _celdas(Pedido pedido, Map<String, String> nombreCliente) {
    final paleta = PaletaPanel.de(context);
    final lineas = pedido.items.length;
    return [
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '#${pedido.numero}',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: paleta.primarioTexto,
            ),
          ),
          Text(
            fechaHoraCorta(pedido.creadoEn),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: ColoresPanel.neutro500),
          ),
        ],
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            nombreCliente[pedido.clienteId] ?? 'Cliente',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: ColoresPanel.neutro900,
            ),
          ),
          Text(
            // El despacho va primero: si falta ancho, se corta lo demás.
            '${despachoLegible(pedido.despacho)} · '
            '${lineas == 1 ? '1 producto' : '$lineas productos'} · '
            '${estadoPedidoLegible(pedido.estado)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: ColoresPanel.neutro500),
          ),
        ],
      ),
      Text(
        pedido.totalCentimos.formatoSoles,
        maxLines: 1,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      if (pedido.estado == EstadoPedido.cancelado)
        const Text('—', style: TextStyle(color: ColoresPanel.neutro500))
      else
        _EtiquetaCobro(pedido),
    ];
  }
}

/// La etiqueta de cobro de un pedido en la lista: "Por revisar" si tiene un
/// comprobante de pago esperando y, si no, su estado de pago.
class _EtiquetaCobro extends ConsumerWidget {
  const _EtiquetaCobro(this.pedido);

  final Pedido pedido;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final porRevisar = ref.watch(
      pedidosConComprobanteProvider.select((ids) => ids.contains(pedido.id)),
    );
    if (porRevisar) {
      final (texto, tono) = etiquetaDeComprobante(EstadoComprobante.pendiente);
      return Etiqueta(texto, tono: tono);
    }
    return Etiqueta(
      estadoPagoLegible(pedido.estadoPago),
      tono: tonoDePago(pedido.estadoPago),
    );
  }
}

/// Un pedido como tarjeta, para celular: a quién, cuándo, cuánto y si ya
/// se cobró.
class _TarjetaPedido extends StatelessWidget {
  const _TarjetaPedido({
    required this.pedido,
    required this.cliente,
    required this.alTocar,
  });

  final Pedido pedido;
  final String cliente;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final lineas = pedido.items.length;
    return TarjetaFila(
      alTocar: alTocar,
      child: Row(
        children: [
          AvatarIniciales(cliente, tamano: 40),
          const SizedBox(width: 12),
          Expanded(
            child: DosLineas(
              '#${pedido.numero} · $cliente',
              '${despachoLegible(pedido.despacho)} · '
                  '${fechaHoraCorta(pedido.creadoEn)} · '
                  '${lineas == 1 ? '1 producto' : '$lineas productos'}',
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                pedido.totalCentimos.formatoSoles,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: ColoresPanel.neutro900,
                ),
              ),
              if (pedido.estado != EstadoPedido.cancelado) ...[
                const SizedBox(height: 4),
                _EtiquetaCobro(pedido),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _CargarMas extends StatelessWidget {
  const _CargarMas({required this.lista, required this.alTocar});

  final ListaPedidos lista;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    if (lista.cargandoMas) {
      return const SizedBox.square(
        dimension: 28,
        child: CircularProgressIndicator(strokeWidth: 2.5),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (lista.falloAlCargarMas)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(
              'No pudimos traer más pedidos. Inténtalo de nuevo.',
              style: TextStyle(fontSize: 13, color: ColoresPanel.peligro500),
            ),
          ),
        OutlinedButton.icon(
          onPressed: alTocar,
          icon: const Icon(Icons.expand_more_rounded),
          label: const Text('Ver pedidos más antiguos'),
        ),
      ],
    );
  }
}

/// Si la lista se está actualizando sola o hay que usar "Actualizar".
class _IndicadorEnVivo extends ConsumerWidget {
  const _IndicadorEnVivo();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final conexion = ref.watch(
      pedidosEnVivoProvider.select((estado) => estado.conexion),
    );
    final (String texto, String ayuda, Color color)? datos = switch (conexion) {
      ConexionPedidos.inactiva => null,
      ConexionPedidos.conectando => (
        'Conectando…',
        'Estamos conectando para mostrarte los pedidos al instante.',
        ColoresPanel.neutro500,
      ),
      ConexionPedidos.conectada => (
        'En vivo',
        'Los pedidos nuevos y sus cambios aparecen solos.',
        ColoresPanel.exito500,
      ),
      ConexionPedidos.desconectada => (
        'Sin conexión en vivo',
        'Los pedidos nuevos no aparecen solos. Usa Actualizar para verlos.',
        ColoresPanel.aviso500,
      ),
    };
    if (datos == null) return const SizedBox.shrink();
    final (texto, ayuda, color) = datos;
    return Tooltip(
      message: ayuda,
      child: Semantics(
        liveRegion: true,
        label: '$texto. $ayuda',
        excludeSemantics: true,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(
              texto,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: ColoresPanel.neutro700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Nombre de la etapa para mostrar.
String nombreGrupo(GrupoPedidos grupo) => switch (grupo) {
  GrupoPedidos.porConfirmar => 'Por confirmar',
  GrupoPedidos.confirmados => 'Confirmados',
  GrupoPedidos.enCamino => 'En camino',
  GrupoPedidos.porRecoger => 'Por recoger',
  GrupoPedidos.entregados => 'Entregados',
  GrupoPedidos.cancelados => 'Cancelados',
};
