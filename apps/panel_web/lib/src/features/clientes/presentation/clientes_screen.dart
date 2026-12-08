import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/rutas.dart';
import '../../../config/tema_panel.dart';
import '../../../shared/formato.dart';
import '../../../shared/widgets/avatar_iniciales.dart';
import '../../../shared/widgets/estados.dart';
import '../../../shared/widgets/etiqueta.dart';
import '../../../shared/widgets/pagina_panel.dart';
import '../../../shared/widgets/pastillas_filtro.dart';
import '../../../shared/widgets/rejilla_indicadores.dart';
import '../../../shared/widgets/tabla_panel.dart';
import '../../../shared/widgets/tarjeta_indicador.dart';
import '../../../shared/widgets/variacion.dart';
import '../../../shared/zona_horaria.dart';
import '../../pedidos/presentation/pedidos_providers.dart';
import '../../reportes/presentation/reportes_providers.dart';
import '../domain/acceso_cliente.dart';
import '../domain/cliente_exportado.dart';
import '../domain/clientes_repositorio.dart';
import '../domain/cuenta_cliente.dart';
import '../domain/resumen_clientes.dart';
import 'cliente_formulario.dart';
import 'clientes_providers.dart';
import 'invitar_dialogo.dart';

/// Clientes del distribuidor: los negocios que le compran, cuánto compran,
/// cuánto deben y si ya pueden pedir desde la app.
///
/// La página se desplaza entera. En pantallas anchas la lista es una tabla;
/// en celular, una tarjeta por cliente.
class ClientesScreen extends ConsumerStatefulWidget {
  const ClientesScreen({super.key});

  /// Desde este ancho de contenido la lista es una tabla.
  static const anchoTabla = 860.0;

  @override
  ConsumerState<ClientesScreen> createState() => _ClientesScreenState();
}

/// Lo que se sabe de un cliente para pintarlo en la lista.
class _Fila {
  const _Fila({
    required this.cliente,
    required this.acceso,
    required this.actividad,
    required this.deuda,
    this.encargado,
  });

  final ClienteNegocio cliente;
  final AccesoCliente acceso;
  final ActividadCliente actividad;
  final DeudaCliente deuda;
  final String? encargado;
}

class _ClientesScreenState extends ConsumerState<ClientesScreen> {
  final _busqueda = TextEditingController();

  /// Null = todos.
  AccesoCliente? _acceso;

  /// Solo los que tienen pagos a crédito vencidos.
  bool _soloVencidos = false;

  bool _exportando = false;

  @override
  void dispose() {
    _busqueda.dispose();
    super.dispose();
  }

  Future<void> _abrirFormulario([ClienteNegocio? cliente]) async {
    final guardado = await ClienteFormulario.mostrar(context, cliente);
    if (guardado == true && mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(
            cliente == null ? 'Cliente creado.' : 'Cambios guardados.',
          ),
        ),
      );
    }
  }

  Future<void> _invitar(ClienteNegocio cliente) {
    return InvitarDialogo.mostrar(
      context,
      clientes: [cliente],
      cliente: cliente,
    );
  }

  void _abrirFicha(ClienteNegocio cliente) =>
      GoRouter.maybeOf(context)?.go('${AppRutas.clientes}/${cliente.id}');

  void _quitarFiltros() => setState(() {
    _busqueda.clear();
    _acceso = null;
    _soloVencidos = false;
  });

  Future<void> _exportar(
    List<_Fila> filas,
    ResumenClientes resumen,
    DateTime ahora,
  ) async {
    final avisos = ScaffoldMessenger.maybeOf(context);
    setState(() => _exportando = true);
    try {
      final guardado = await ref
          .read(exportadorProvider)
          .exportarClientes(
            anio: resumen.anio,
            dia: diaDistribuidor(ahora),
            clientes: [
              for (final f in filas)
                ClienteExportado(
                  nombre: f.cliente.nombreNegocio,
                  documento: f.cliente.documento,
                  encargado: f.encargado,
                  telefono: f.cliente.telefono,
                  direccion: f.cliente.direccion,
                  referencia: f.cliente.referencia,
                  estado: _singular(f.acceso),
                  pago: f.cliente.creditoHabilitado ? 'Crédito' : 'Contado',
                  limiteCreditoCentimos: f.cliente.creditoHabilitado
                      ? f.cliente.limiteCreditoCentimos
                      : null,
                  plazoCreditoDias: f.cliente.creditoHabilitado
                      ? f.cliente.plazoCreditoDias
                      : null,
                  ultimoPedido: f.actividad.ultimoPedido,
                  comprasAnioCentimos: f.actividad.comprasAnioCentimos,
                  pedidosAnio: f.actividad.pedidosAnio,
                  debeCentimos: f.deuda.porCobrarCentimos,
                  vencidoCentimos: f.deuda.vencidoCentimos,
                ),
            ],
          );
      if (!guardado) return;
      avisos?.showSnackBar(
        const SnackBar(content: Text('Se descargó el Excel de clientes.')),
      );
    } catch (_) {
      avisos?.showSnackBar(
        const SnackBar(
          content: Text('No pudimos generar el archivo. Inténtalo de nuevo.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _exportando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final consulta = ref.watch(clientesProvider);
    final personas =
        ref.watch(personasClienteProvider).value ?? const <PersonaCliente>[];
    final invitaciones =
        ref.watch(invitacionesProvider).value ?? const <Invitacion>[];
    final ahora = ref.watch(relojProvider)();
    final deudas =
        ref.watch(deudasClientesProvider).value ??
        const <String, DeudaCliente>{};
    final consultaPedidos = ref.watch(pedidosParaClientesProvider);
    final clientes = consulta.value;

    // Sin clientes (cargando, error o lista vacía): solo el aviso.
    if (clientes == null || clientes.isEmpty) {
      final Widget aviso;
      if (clientes == null) {
        aviso = consulta.hasError
            ? EstadoAviso.error(
                alReintentar: () => ref.invalidate(clientesProvider),
              )
            : const EstadoCarga();
      } else {
        aviso = EstadoAviso(
          icono: Icons.storefront_outlined,
          titulo: 'Aún no tienes clientes',
          mensaje:
              'Registra a los negocios que te compran y dales un código para '
              'que pidan desde la app.',
          accion: FilledButton.icon(
            onPressed: _abrirFormulario,
            icon: const Icon(Icons.add),
            label: const Text('Nuevo cliente'),
          ),
        );
      }
      return PaginaDeslizable(
        titulo: 'Clientes',
        descripcion: 'Los negocios que te compran.',
        contenido: (_, _) => [
          SliverFillRemaining(hasScrollBody: false, child: aviso),
        ],
      );
    }

    final resumen = resumirClientes(
      clientes,
      consultaPedidos.value ?? const [],
      ahora,
    );
    final filas = [
      for (final c in clientes)
        _Fila(
          cliente: c,
          acceso: accesoDe(
            c,
            personas: personas,
            invitaciones: invitaciones,
            ahora: ahora,
          ),
          actividad: resumen.de(c.id),
          deuda: deudas[c.id] ?? DeudaCliente.ninguna,
          encargado: personas
              .where((p) => p.clienteNegocioId == c.id)
              .map((p) => p.nombre)
              .nonNulls
              .firstOrNull,
        ),
    ];
    final visibles = {
      for (final c in filtrarClientes(clientes, _busqueda.text)) c.id,
    };
    final acceso = _acceso;
    final filtradas = [
      for (final f in filas)
        if (visibles.contains(f.cliente.id) &&
            (acceso == null || f.acceso == acceso) &&
            (!_soloVencidos || f.deuda.tieneVencido))
          f,
    ];

    // En pantallas anchas el buscador va arriba, junto a los botones.
    final buscadorArriba = MediaQuery.sizeOf(context).width >= 1200;
    final buscador = TextField(
      controller: _busqueda,
      onChanged: (_) => setState(() {}),
      decoration: const InputDecoration(
        hintText: 'Buscar por nombre, RUC o dirección',
        prefixIcon: Icon(Icons.search),
        isDense: true,
      ),
    );

    return PaginaDeslizable(
      titulo: 'Clientes',
      descripcion: clientes.length == 1
          ? '1 negocio registrado.'
          : '${clientes.length} negocios registrados.',
      acciones: [
        if (buscadorArriba) SizedBox(width: 280, child: buscador),
        OutlinedButton.icon(
          onPressed: _exportando || filtradas.isEmpty
              ? null
              : () => _exportar(filtradas, resumen, ahora),
          icon: const Icon(Icons.download_rounded, size: 18),
          label: const Text('Exportar'),
        ),
        FilledButton.icon(
          onPressed: _abrirFormulario,
          icon: const Icon(Icons.add),
          label: const Text('Nuevo cliente'),
        ),
      ],
      contenido: (context, ancho) {
        final enTabla = ancho >= ClientesScreen.anchoTabla;
        return [
          SliverToBoxAdapter(
            child: _Indicadores(
              resumen: resumen,
              ancho: ancho,
              ahora: ahora,
              // Mientras llegan los pedidos no hay números que mostrar.
              conCompras: consultaPedidos.hasValue,
              invitados: filas
                  .where((f) => f.acceso == AccesoCliente.invitado)
                  .length,
            ),
          ),
          SliverToBoxAdapter(child: SizedBox(height: enTabla ? 20 : 16)),
          if (!buscadorArriba) ...[
            SliverToBoxAdapter(child: buscador),
            const SliverToBoxAdapter(child: SizedBox(height: 12)),
          ],
          SliverToBoxAdapter(
            child: PastillasFiltro(
              enUnaFila: !enTabla,
              pastillas: [
                PastillaFiltro(
                  texto: 'Todos (${filas.length})',
                  seleccionada: acceso == null,
                  alTocar: () => setState(() => _acceso = null),
                ),
                for (final opcion in AccesoCliente.values)
                  PastillaFiltro(
                    texto:
                        '${_plural(opcion)} '
                        '(${filas.where((f) => f.acceso == opcion).length})',
                    seleccionada: acceso == opcion,
                    alTocar: () => setState(() => _acceso = opcion),
                  ),
                // Se combina con los de antes: por ejemplo, invitados que
                // además deben.
                PastillaFiltro(
                  icono: Icons.warning_amber_rounded,
                  texto:
                      'Con deuda vencida '
                      '(${filas.where((f) => f.deuda.tieneVencido).length})',
                  seleccionada: _soloVencidos,
                  alTocar: () => setState(() => _soloVencidos = !_soloVencidos),
                ),
              ],
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 16)),
          if (filtradas.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 48),
                child: EstadoAviso(
                  icono: Icons.search_off_rounded,
                  titulo: 'Ningún cliente coincide',
                  mensaje: 'Prueba con otra palabra o quita los filtros.',
                  accion: OutlinedButton(
                    onPressed: _quitarFiltros,
                    child: const Text('Quitar filtros'),
                  ),
                ),
              ),
            )
          else if (enTabla)
            _tabla(
              filtradas,
              resumen,
              ahora,
              conEncargado: ancho >= 1080,
              conCompras: consultaPedidos.hasValue,
            )
          else
            SliverList.separated(
              itemCount: filtradas.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, indice) {
                final fila = filtradas[indice];
                return _TarjetaCliente(
                  fila: fila,
                  anio: resumen.anio,
                  ahora: ahora,
                  conCompras: consultaPedidos.hasValue,
                  alTocar: () => _abrirFicha(fila.cliente),
                  menu: _menu(fila),
                );
              },
            ),
        ];
      },
    );
  }

  Widget _tabla(
    List<_Fila> filas,
    ResumenClientes resumen,
    DateTime ahora, {
    required bool conEncargado,
    required bool conCompras,
  }) {
    return SliverTablaPanel(
      columnas: [
        const ColumnaTabla('Negocio', flex: 3),
        if (conEncargado) const ColumnaTabla('Encargado', flex: 2),
        const ColumnaTabla('Último pedido', ancho: 120),
        ColumnaTabla('Compras ${resumen.anio}', ancho: 120, aLaDerecha: true),
        const ColumnaTabla('Debe', ancho: 130, aLaDerecha: true),
        const ColumnaTabla('Estado', ancho: 104),
        const ColumnaTabla('', ancho: 40, aLaDerecha: true),
      ],
      cantidadFilas: filas.length,
      // Tocar un cliente abre su ficha: compras, pedidos, pagos y deuda.
      alTocarFila: (indice) => _abrirFicha(filas[indice].cliente),
      celdasDeFila: (context, indice) {
        final fila = filas[indice];
        final cliente = fila.cliente;
        return [
          Row(
            children: [
              AvatarIniciales(cliente.nombreNegocio),
              const SizedBox(width: 12),
              Expanded(
                child: _DosLineas(
                  cliente.nombreNegocio,
                  _documento(cliente),
                  negrita: true,
                ),
              ),
            ],
          ),
          if (conEncargado)
            _DosLineas(
              fila.encargado ?? cliente.telefono ?? 'Sin contacto',
              fila.encargado == null ? null : cliente.telefono,
            ),
          _UltimoPedido(
            fila.actividad.ultimoPedido,
            ahora: ahora,
            conCompras: conCompras,
          ),
          Text(
            conCompras ? fila.actividad.comprasAnioCentimos.formatoSoles : '…',
            maxLines: 1,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: ColoresPanel.neutro900,
            ),
          ),
          _CeldaDeuda(fila.deuda),
          Etiqueta(_singular(fila.acceso), tono: _tono(fila.acceso)),
          _menu(fila),
        ];
      },
    );
  }

  /// Acciones de un cliente: ficha, editar e invitar.
  Widget _menu(_Fila fila) {
    final cliente = fila.cliente;
    final puedeInvitar =
        fila.acceso == AccesoCliente.sinAcceso ||
        fila.acceso == AccesoCliente.invitado;
    return PopupMenuButton<String>(
      tooltip: 'Acciones de ${cliente.nombreNegocio}',
      icon: const Icon(Icons.more_vert_rounded, size: 20),
      onSelected: (accion) => switch (accion) {
        'ficha' => _abrirFicha(cliente),
        'editar' => _abrirFormulario(cliente),
        _ => _invitar(cliente),
      },
      itemBuilder: (_) => [
        const PopupMenuItem(value: 'ficha', child: Text('Ver ficha')),
        const PopupMenuItem(value: 'editar', child: Text('Editar')),
        if (puedeInvitar)
          PopupMenuItem(
            value: 'invitar',
            child: Text(
              fila.acceso == AccesoCliente.invitado
                  ? 'Dar otro código'
                  : 'Invitar a la app',
            ),
          ),
      ],
    );
  }
}

String? _documento(ClienteNegocio cliente) {
  final documento = cliente.documento;
  if (documento == null) return null;
  return '${documento.length == 8 ? 'DNI' : 'RUC'} $documento';
}

String _singular(AccesoCliente acceso) => switch (acceso) {
  AccesoCliente.conAcceso => 'Ya entra',
  AccesoCliente.invitado => 'Invitado',
  AccesoCliente.sinAcceso => 'Sin invitar',
  AccesoCliente.inactivo => 'Inactivo',
};

String _plural(AccesoCliente acceso) => switch (acceso) {
  AccesoCliente.conAcceso => 'Ya entran',
  AccesoCliente.invitado => 'Invitados',
  AccesoCliente.sinAcceso => 'Sin invitar',
  AccesoCliente.inactivo => 'Inactivos',
};

TonoEtiqueta _tono(AccesoCliente acceso) => switch (acceso) {
  AccesoCliente.conAcceso => TonoEtiqueta.exito,
  AccesoCliente.invitado => TonoEtiqueta.aviso,
  AccesoCliente.sinAcceso => TonoEtiqueta.neutro,
  AccesoCliente.inactivo => TonoEtiqueta.peligro,
};

class _Indicadores extends StatelessWidget {
  const _Indicadores({
    required this.resumen,
    required this.ancho,
    required this.ahora,
    required this.conCompras,
    required this.invitados,
  });

  final ResumenClientes resumen;
  final double ancho;
  final DateTime ahora;
  final bool conCompras;
  final int invitados;

  @override
  Widget build(BuildContext context) {
    final ticket = resumen.ticketMesCentimos;
    final variacion = variacionPorcentual(
      ticket,
      resumen.ticketMesAnteriorCentimos,
    );
    final mesAnterior = nombreMes(
      horaDistribuidor(ahora).month == 1
          ? 12
          : horaDistribuidor(ahora).month - 1,
    );

    return RejillaIndicadores(
      ancho: ancho,
      tarjetas: [
        TarjetaIndicador(
          etiqueta: 'Clientes activos',
          valor: conCompras ? '${resumen.compraron30}' : '…',
          icono: Icons.groups_outlined,
          tono: TonoEtiqueta.exito,
          detalle: const Text('Compraron en los últimos 30 días.'),
        ),
        TarjetaIndicador(
          etiqueta: 'Invitaciones pendientes',
          valor: '$invitados',
          icono: Icons.key_outlined,
          tono: TonoEtiqueta.aviso,
          alTocar: () => GoRouter.maybeOf(context)?.go(AppRutas.invitaciones),
          detalle: Text(
            invitados == 0
                ? 'Nadie con código por usar.'
                : 'Aún no usan su código.',
            style: invitados == 0
                ? null
                : const TextStyle(color: ColoresPanel.aviso500),
          ),
        ),
        TarjetaIndicador(
          etiqueta: 'Ticket promedio',
          valor: !conCompras
              ? '…'
              : ticket == null
              ? '—'
              : ticket.formatoSoles,
          icono: Icons.trending_up_rounded,
          detalle: ticket == null
              ? const Text('Sin pedidos este mes.')
              : variacion == null
              ? const Text('Por pedido, este mes.')
              : Variacion(
                  sube: variacion >= 0,
                  texto: '${variacion.abs()}% vs $mesAnterior',
                ),
        ),
        TarjetaIndicador(
          etiqueta: 'Sin comprar +30 días',
          valor: conCompras ? '${resumen.sinComprar30}' : '…',
          icono: Icons.schedule_rounded,
          tono: resumen.sinComprar30 > 0
              ? TonoEtiqueta.peligro
              : TonoEtiqueta.neutro,
          detalle: Text(
            resumen.sinComprar30 > 0
                ? 'Oportunidad de reactivar.'
                : 'Todos compraron hace poco.',
            style: resumen.sinComprar30 > 0 && conCompras
                ? const TextStyle(color: ColoresPanel.peligro500)
                : null,
          ),
        ),
      ],
    );
  }
}

/// Un cliente en celular: lo mismo que una fila de la tabla, en tarjeta.
class _TarjetaCliente extends StatelessWidget {
  const _TarjetaCliente({
    required this.fila,
    required this.anio,
    required this.ahora,
    required this.conCompras,
    required this.alTocar,
    required this.menu,
  });

  final _Fila fila;
  final int anio;
  final DateTime ahora;
  final bool conCompras;
  final VoidCallback alTocar;
  final Widget menu;

  @override
  Widget build(BuildContext context) {
    final cliente = fila.cliente;
    final deuda = fila.deuda;
    final detalle = [?_documento(cliente), ?fila.encargado].join(' · ');
    return Material(
      color: ColoresPanel.blanco,
      elevation: elevacionTarjeta,
      shadowColor: sombraTarjeta,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: ColoresPanel.neutro200),
      ),
      child: InkWell(
        onTap: alTocar,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 4, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  AvatarIniciales(cliente.nombreNegocio, tamano: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _DosLineas(
                      cliente.nombreNegocio,
                      detalle.isEmpty ? null : detalle,
                      negrita: true,
                    ),
                  ),
                  menu,
                ],
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Etiqueta(_singular(fila.acceso), tono: _tono(fila.acceso)),
                    if (deuda.tieneVencido)
                      Etiqueta(
                        'Vencido ${deuda.vencidoCentimos.formatoSoles}',
                        tono: TonoEtiqueta.peligro,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _Dato(
                        'Último pedido',
                        _UltimoPedido(
                          fila.actividad.ultimoPedido,
                          ahora: ahora,
                          conCompras: conCompras,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _Dato(
                        'Compras $anio',
                        Text(
                          conCompras
                              ? fila.actividad.comprasAnioCentimos.formatoSoles
                              : '…',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _Dato(
                        'Debe',
                        Text(
                          deuda.tieneDeuda
                              ? deuda.porCobrarCentimos.formatoSoles
                              : '—',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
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
}

/// Un dato con su rótulo encima, para las tarjetas de celular.
class _Dato extends StatelessWidget {
  const _Dato(this.rotulo, this.valor);

  final String rotulo;
  final Widget valor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          rotulo,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11, color: ColoresPanel.neutro500),
        ),
        const SizedBox(height: 2),
        DefaultTextStyle.merge(
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: ColoresPanel.neutro900,
          ),
          child: valor,
        ),
      ],
    );
  }
}

/// Hace cuánto compró; en rojo si pasó de [diasParaActivo] días.
class _UltimoPedido extends StatelessWidget {
  const _UltimoPedido(
    this.momento, {
    required this.ahora,
    required this.conCompras,
  });

  final DateTime? momento;
  final DateTime ahora;
  final bool conCompras;

  @override
  Widget build(BuildContext context) {
    final momento = this.momento;
    if (!conCompras) return const Text('…');
    if (momento == null) {
      return const Text('—', style: TextStyle(color: ColoresPanel.neutro500));
    }
    final hacePoco = diasDesde(momento, ahora) <= diasParaActivo;
    return Text(
      haceCuanto(momento, ahora),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: hacePoco
          ? null
          : const TextStyle(
              color: ColoresPanel.peligro500,
              fontWeight: FontWeight.w600,
            ),
    );
  }
}

class _DosLineas extends StatelessWidget {
  const _DosLineas(this.principal, this.secundaria, {this.negrita = false});

  final String principal;
  final String? secundaria;
  final bool negrita;

  @override
  Widget build(BuildContext context) {
    final secundaria = this.secundaria;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          principal,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: negrita
              ? const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: ColoresPanel.neutro900,
                )
              : null,
        ),
        if (secundaria != null && secundaria.isNotEmpty)
          Text(
            secundaria,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: ColoresPanel.neutro500),
          ),
      ],
    );
  }
}

/// Lo que falta cobrarle y, si algo ya venció, cuánto.
class _CeldaDeuda extends StatelessWidget {
  const _CeldaDeuda(this.deuda);

  final DeudaCliente deuda;

  @override
  Widget build(BuildContext context) {
    if (!deuda.tieneDeuda) {
      return const Text(
        '—',
        textAlign: TextAlign.right,
        style: TextStyle(color: ColoresPanel.neutro500),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          deuda.porCobrarCentimos.formatoSoles,
          maxLines: 1,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: ColoresPanel.neutro900,
          ),
        ),
        if (deuda.tieneVencido)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Etiqueta(
              'Vencido ${deuda.vencidoCentimos.formatoSoles}',
              tono: TonoEtiqueta.peligro,
            ),
          ),
      ],
    );
  }
}
