import 'dart:developer' as developer;

import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/tema_panel.dart';
import '../../../shared/formato.dart';
import '../../../shared/zona_horaria.dart';
import '../../../shared/widgets/estados.dart';
import '../../../shared/widgets/pagina_panel.dart';
import '../../../shared/widgets/pastillas_filtro.dart';
import '../../../shared/widgets/rejilla_indicadores.dart';
import '../../../shared/widgets/tabla_panel.dart';
import '../../../shared/widgets/tarjeta_fila.dart';
import '../../../shared/widgets/tarjeta_indicador.dart';
import '../../clientes/presentation/clientes_providers.dart';
import '../../productos/presentation/catalogo_providers.dart';
import '../domain/periodo.dart';
import '../domain/reporte_ventas.dart';
import 'reportes_providers.dart';

/// Desgloses del reporte.
enum _Desglose { producto, cliente, categoria }

/// Ventas de un periodo: indicadores, desglose por producto, cliente o
/// categoría, y exportación de los pedidos a Excel.
class ReportesScreen extends ConsumerStatefulWidget {
  const ReportesScreen({super.key});

  @override
  ConsumerState<ReportesScreen> createState() => _ReportesScreenState();
}

class _ReportesScreenState extends ConsumerState<ReportesScreen> {
  /// Null hasta el primer `build`, que lo fija en "este mes".
  Periodo? _periodo;
  _Desglose _desglose = _Desglose.producto;
  bool _exportando = false;

  Future<void> _elegirFechas(Periodo actual, DateTime ahora) async {
    // El calendario trabaja con días: se le dan los del distribuidor.
    final hoy = diaDistribuidor(ahora);
    DateTime dia(DateTime d) => DateTime(d.year, d.month, d.day);
    final elegido = await showDateRangePicker(
      context: context,
      firstDate: DateTime(hoy.year - 3),
      lastDate: dia(hoy),
      initialDateRange: DateTimeRange(
        start: dia(actual.desde),
        end: dia(actual.ultimoDia),
      ),
      helpText: 'Elige el periodo del reporte',
      saveText: 'Aplicar',
    );
    if (elegido == null || !mounted) return;
    setState(() => _periodo = periodoEntre(elegido.start, elegido.end));
  }

  Future<void> _exportar(
    Periodo periodo,
    List<Pedido> pedidos,
    Map<String, String> nombreCliente,
  ) async {
    if (_exportando) return;
    final avisos = ScaffoldMessenger.maybeOf(context);
    setState(() => _exportando = true);
    try {
      await ref
          .read(exportadorProvider)
          .exportarPedidos(
            pedidos: pedidos,
            nombreCliente: nombreCliente,
            periodo: periodo,
          );
      avisos?.showSnackBar(
        SnackBar(
          content: Text(
            pedidos.length == 1
                ? 'Se descargó el Excel con 1 pedido.'
                : 'Se descargó el Excel con ${pedidos.length} pedidos.',
          ),
        ),
      );
    } catch (e, st) {
      developer.log(
        'No se pudo exportar a Excel.',
        name: 'reportes',
        error: e,
        stackTrace: st,
      );
      avisos?.showSnackBar(
        const SnackBar(
          content: Text('No pudimos generar el Excel. Inténtalo de nuevo.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _exportando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ahora = ref.watch(relojProvider)();
    final periodo = _periodo ??= periodoRapido(PeriodoRapido.esteMes, ahora);
    final consulta = ref.watch(pedidosDelPeriodoProvider(periodo));
    final clientes =
        ref.watch(clientesProvider).value ?? const <ClienteNegocio>[];
    final productos = ref.watch(productosProvider).value ?? const <Producto>[];
    final categorias =
        ref.watch(categoriasProvider).value ?? const <Categoria>[];
    final nombreCliente = {for (final c in clientes) c.id: c.nombreNegocio};
    final pedidos = consulta.value;

    final reporte = pedidos == null
        ? null
        : _Reporte(
            reporte: armarReporte(
              pedidos,
              nombreCliente: nombreCliente,
              categoriaDeProducto: {
                for (final p in productos) p.id: p.categoriaId,
              },
              nombreCategoria: {for (final c in categorias) c.id: c.nombre},
            ),
            unidadDeProducto: {for (final p in productos) p.id: p.unidadBase},
            desglose: _desglose,
            alCambiarDesglose: (d) => setState(() => _desglose = d),
          );

    return PaginaDeslizable(
      titulo: 'Reportes',
      descripcion: 'Ventas del ${periodo.descripcion}.',
      acciones: [
        FilledButton.icon(
          onPressed: pedidos == null || pedidos.isEmpty || _exportando
              ? null
              : () => _exportar(periodo, pedidos, nombreCliente),
          icon: _exportando
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.download_rounded),
          label: const Text('Exportar a Excel'),
        ),
      ],
      contenido: (context, ancho) => [
        SliverToBoxAdapter(
          child: PastillasFiltro(
            // En celular, una sola fila que se desliza de lado.
            enUnaFila: ancho < 600,
            pastillas: [
              for (final rapido in PeriodoRapido.values)
                PastillaFiltro(
                  texto: _nombrePeriodo(rapido),
                  seleccionada: periodo.rapido == rapido,
                  alTocar: () =>
                      setState(() => _periodo = periodoRapido(rapido, ahora)),
                ),
              PastillaFiltro(
                icono: Icons.date_range_rounded,
                colorIcono: ColoresPanel.neutro700,
                texto: periodo.rapido == null
                    ? periodo.descripcion
                    : 'Elegir fechas',
                seleccionada: periodo.rapido == null,
                alTocar: () => _elegirFechas(periodo, ahora),
              ),
            ],
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 16)),
        if (reporte == null)
          SliverFillRemaining(
            hasScrollBody: false,
            child: consulta.hasError
                ? EstadoAviso.error(
                    alReintentar: () =>
                        ref.invalidate(pedidosDelPeriodoProvider(periodo)),
                  )
                : const EstadoCarga(),
          )
        else
          ...reporte.slivers(ancho),
      ],
    );
  }
}

String _nombrePeriodo(PeriodoRapido rapido) => switch (rapido) {
  PeriodoRapido.esteMes => 'Este mes',
  PeriodoRapido.mesPasado => 'Mes pasado',
  PeriodoRapido.ultimos7Dias => 'Últimos 7 días',
  PeriodoRapido.ultimos30Dias => 'Últimos 30 días',
};

/// El reporte ya calculado: indicadores, selector de desglose y sus filas.
class _Reporte {
  const _Reporte({
    required this.reporte,
    required this.unidadDeProducto,
    required this.desglose,
    required this.alCambiarDesglose,
  });

  /// Desde este ancho las filas son una tabla; por debajo, tarjetas.
  static const _anchoTabla = 640.0;

  final ReporteVentas reporte;
  final Map<String, String> unidadDeProducto;
  final _Desglose desglose;
  final ValueChanged<_Desglose> alCambiarDesglose;

  /// Lo que va en la página, que se desplaza entera.
  List<Widget> slivers(double ancho) {
    final filas = switch (desglose) {
      _Desglose.producto => reporte.porProducto,
      _Desglose.cliente => reporte.porCliente,
      _Desglose.categoria => reporte.porCategoria,
    };
    final enTabla = ancho >= _anchoTabla;
    // En celular los rótulos van cortos para que no se partan en dos líneas.
    final corto = ancho < 480;

    final selector = SegmentedButton<_Desglose>(
      showSelectedIcon: false,
      segments: [
        ButtonSegment(
          value: _Desglose.producto,
          label: Text(corto ? 'Producto' : 'Por producto'),
        ),
        ButtonSegment(
          value: _Desglose.cliente,
          label: Text(corto ? 'Cliente' : 'Por cliente'),
        ),
        ButtonSegment(
          value: _Desglose.categoria,
          label: Text(corto ? 'Categoría' : 'Por categoría'),
        ),
      ],
      selected: {desglose},
      onSelectionChanged: (s) => alCambiarDesglose(s.first),
    );

    return [
      SliverToBoxAdapter(
        child: RejillaIndicadores(
          ancho: ancho,
          tarjetas: [
            TarjetaIndicador(
              etiqueta: 'Ventas',
              valor: reporte.ventasCentimos.formatoSoles,
              icono: Icons.trending_up_rounded,
              detalle: Text(
                reporte.porCobrarCentimos == 0
                    ? 'Todo cobrado.'
                    : 'Falta cobrar ${reporte.porCobrarCentimos.formatoSoles}.',
              ),
            ),
            TarjetaIndicador(
              etiqueta: 'Pedidos',
              valor: '${reporte.pedidos}',
              icono: Icons.receipt_long_outlined,
              detalle: Text(
                reporte.cancelados == 0
                    ? 'Ninguno cancelado.'
                    : reporte.cancelados == 1
                    ? '1 cancelado, que no cuenta.'
                    : '${reporte.cancelados} cancelados, que no cuentan.',
              ),
            ),
            TarjetaIndicador(
              etiqueta: 'Ticket promedio',
              valor: reporte.ticketPromedioCentimos.formatoSoles,
              icono: Icons.sell_outlined,
              detalle: const Text('Venta promedio por pedido.'),
            ),
            TarjetaIndicador(
              etiqueta: 'Clientes que compraron',
              valor: '${reporte.clientes}',
              icono: Icons.storefront_outlined,
              detalle: const Text('Con al menos un pedido.'),
            ),
          ],
        ),
      ),
      const SliverToBoxAdapter(child: SizedBox(height: 16)),
      SliverToBoxAdapter(
        child: corto
            ? SizedBox(width: double.infinity, child: selector)
            : Align(alignment: Alignment.centerLeft, child: selector),
      ),
      const SliverToBoxAdapter(child: SizedBox(height: 12)),
      if (filas.isEmpty)
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: EstadoAviso(
              icono: Icons.insights_outlined,
              titulo: 'Sin ventas en este periodo',
              mensaje:
                  'Prueba con otro periodo. Los pedidos cancelados no cuentan '
                  'como venta.',
            ),
          ),
        )
      else if (enTabla)
        _tabla(filas)
      else
        SliverList.separated(
          itemCount: filas.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, indice) => _tarjeta(filas[indice]),
        ),
    ];
  }

  String _cantidad(FilaReporte fila) {
    final unidad = unidadDeProducto[fila.clave];
    return switch (desglose) {
      _Desglose.producto when unidad != null => cantidadConUnidad(
        fila.cantidad,
        unidad,
      ),
      _Desglose.cliente =>
        fila.cantidad == 1 ? '1 pedido' : '${fila.cantidad} pedidos',
      _ => fila.cantidad == 1 ? '1 unidad' : '${fila.cantidad} unidades',
    };
  }

  Widget _barra(FilaReporte fila, int parte) => ClipRRect(
    borderRadius: BorderRadius.circular(999),
    child: LinearProgressIndicator(
      value: parte / 100,
      minHeight: 6,
      color: ColoresPanel.primario500,
      backgroundColor: ColoresPanel.neutro100,
      semanticsLabel: 'Parte del total de ${fila.nombre}',
    ),
  );

  /// Una fila del reporte como tarjeta, para celular.
  Widget _tarjeta(FilaReporte fila) {
    final parte = porcentajeDe(fila.centimos, reporte.ventasCentimos);
    return TarjetaFila(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: DosLineas(
                  fila.nombre,
                  '${_cantidad(fila)} · $parte% del total',
                ),
              ),
              const SizedBox(width: 12),
              Text(
                fila.centimos.formatoSoles,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: ColoresPanel.neutro900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _barra(fila, parte),
        ],
      ),
    );
  }

  Widget _tabla(List<FilaReporte> filas) {
    final esCliente = desglose == _Desglose.cliente;
    return SliverTablaPanel(
      columnas: [
        ColumnaTabla(switch (desglose) {
          _Desglose.producto => 'Producto',
          _Desglose.cliente => 'Cliente',
          _Desglose.categoria => 'Categoría',
        }, flex: 3),
        ColumnaTabla(
          esCliente ? 'Pedidos' : 'Unidades',
          ancho: 130,
          aLaDerecha: true,
        ),
        const ColumnaTabla('Ventas', ancho: 120, aLaDerecha: true),
        const ColumnaTabla('Parte del total', ancho: 170),
      ],
      cantidadFilas: filas.length,
      celdasDeFila: (context, indice) {
        final fila = filas[indice];
        final parte = porcentajeDe(fila.centimos, reporte.ventasCentimos);
        final unidad = unidadDeProducto[fila.clave];
        return [
          Text(
            fila.nombre,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: ColoresPanel.neutro900,
            ),
          ),
          Text(
            desglose == _Desglose.producto && unidad != null
                ? cantidadConUnidad(fila.cantidad, unidad)
                : '${fila.cantidad}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            fila.centimos.formatoSoles,
            maxLines: 1,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          Row(
            children: [
              Expanded(child: _barra(fila, parte)),
              SizedBox(
                width: 44,
                child: Text(
                  '$parte%',
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontSize: 12,
                    color: ColoresPanel.neutro700,
                  ),
                ),
              ),
            ],
          ),
        ];
      },
    );
  }
}
