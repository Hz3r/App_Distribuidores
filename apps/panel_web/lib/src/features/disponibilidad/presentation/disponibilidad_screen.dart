import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/tema_panel.dart';
import '../../../shared/formato.dart';
import '../../../shared/widgets/estados.dart';
import '../../../shared/widgets/etiqueta.dart';
import '../../../shared/widgets/pagina_panel.dart';
import '../../../shared/widgets/pastillas_filtro.dart';
import '../../../shared/widgets/rejilla_indicadores.dart';
import '../../../shared/widgets/tabla_panel.dart';
import '../../../shared/widgets/tarjeta_fila.dart';
import '../../../shared/widgets/tarjeta_indicador.dart';
import '../../productos/domain/filtro_productos.dart';
import '../../productos/presentation/catalogo_providers.dart';
import '../../sesion/presentation/control_acceso.dart';
import '../domain/disponibilidad.dart';
import 'actualizar_disponibilidad_dialogo.dart';

/// Cuánto ofrece el distribuidor de cada producto, cuánto está reservado en
/// pedidos y cuánto queda para pedir. No es un inventario: el distribuidor
/// declara la cantidad y los pedidos la van descontando.
class DisponibilidadScreen extends ConsumerStatefulWidget {
  const DisponibilidadScreen({super.key});

  @override
  ConsumerState<DisponibilidadScreen> createState() =>
      _DisponibilidadScreenState();
}

class _DisponibilidadScreenState extends ConsumerState<DisponibilidadScreen> {
  /// Desde este ancho la lista es una tabla; por debajo, tarjetas.
  static const _anchoTabla = 640.0;

  final _busqueda = TextEditingController();

  /// Null = todos los niveles.
  NivelDisponibilidad? _nivel;

  @override
  void dispose() {
    _busqueda.dispose();
    super.dispose();
  }

  Future<void> _actualizar(Producto producto) async {
    final guardado = await ActualizarDisponibilidadDialogo.mostrar(
      context,
      producto,
    );
    if (guardado == true && mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text('Disponibilidad de ${producto.nombre} actualizada.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final consulta = ref.watch(productosProvider);
    final esAdmin =
        ref.watch(membresiaActivaProvider)?.rol == RolMembresia.admin;
    final productos = consulta.value;

    final Widget? aviso;
    if (productos == null) {
      aviso = consulta.hasError
          ? EstadoAviso.error(
              alReintentar: () => ref.invalidate(productosProvider),
            )
          : const EstadoCarga();
    } else if (productos.isEmpty) {
      aviso = const EstadoAviso(
        icono: Icons.inventory_2_outlined,
        titulo: 'Aún no tienes productos',
        mensaje:
            'Crea tus productos en la sección Productos y aquí indicas cuánto '
            'puedes ofrecer de cada uno.',
      );
    } else {
      aviso = null;
    }

    return PaginaDeslizable(
      titulo: 'Disponibilidad',
      descripcion:
          'Indicas cuánto puedes ofrecer y cada pedido lo descuenta. Si un '
          'pedido se cancela, la cantidad vuelve sola.',
      contenido: (context, ancho) {
        if (productos == null || aviso != null) {
          return [SliverFillRemaining(hasScrollBody: false, child: aviso)];
        }
        return _contenido(productos, esAdmin, ancho);
      },
    );
  }

  List<Widget> _contenido(
    List<Producto> productos,
    bool esAdmin,
    double ancho,
  ) {
    int contar(NivelDisponibilidad nivel) =>
        productos.where((p) => nivelDe(p) == nivel).length;
    final agotados = contar(NivelDisponibilidad.agotado);
    final bajos = contar(NivelDisponibilidad.bajo);
    final conReserva = productos.where((p) => p.stockComprometido > 0).length;

    final nivel = _nivel;
    final filtrados = [
      for (final p in filtrarProductos(productos, busqueda: _busqueda.text))
        if (nivel == null || nivelDe(p) == nivel) p,
    ];
    final enTabla = ancho >= _anchoTabla;
    final buscador = TextField(
      controller: _busqueda,
      onChanged: (_) => setState(() {}),
      decoration: const InputDecoration(
        hintText: 'Buscar producto',
        prefixIcon: Icon(Icons.search),
        isDense: true,
      ),
    );

    return [
      SliverToBoxAdapter(
        child: RejillaIndicadores(
          ancho: ancho,
          porFila: 3,
          tarjetas: [
            TarjetaIndicador(
              etiqueta: 'Con reservas en pedidos',
              valor: '$conReserva',
              icono: Icons.schedule_rounded,
              detalle: const Text('Apartados en pedidos sin entregar.'),
            ),
            TarjetaIndicador(
              etiqueta: 'Con poca disponibilidad',
              valor: '$bajos',
              icono: Icons.trending_down_rounded,
              tono: TonoEtiqueta.aviso,
              detalle: Text(
                bajos == 0 ? 'Ninguno por ahora.' : 'Conviene reponerlos.',
              ),
              alTocar: () => setState(() => _nivel = NivelDisponibilidad.bajo),
            ),
            TarjetaIndicador(
              etiqueta: 'Agotados',
              valor: '$agotados',
              icono: Icons.block_rounded,
              tono: TonoEtiqueta.peligro,
              detalle: Text(
                agotados == 0
                    ? 'Ninguno por ahora.'
                    : 'Tus clientes no pueden pedirlos.',
              ),
              alTocar: () =>
                  setState(() => _nivel = NivelDisponibilidad.agotado),
            ),
          ],
        ),
      ),
      SliverToBoxAdapter(child: SizedBox(height: enTabla ? 20 : 16)),
      SliverToBoxAdapter(
        child: enTabla
            ? Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(width: 320, child: buscador),
              )
            : buscador,
      ),
      const SliverToBoxAdapter(child: SizedBox(height: 12)),
      SliverToBoxAdapter(
        child: PastillasFiltro(
          enUnaFila: !enTabla,
          pastillas: [
            PastillaFiltro(
              texto: 'Todos (${productos.length})',
              seleccionada: nivel == null,
              alTocar: () => setState(() => _nivel = null),
            ),
            PastillaFiltro(
              texto: 'Poca disponibilidad ($bajos)',
              seleccionada: nivel == NivelDisponibilidad.bajo,
              alTocar: () => setState(() => _nivel = NivelDisponibilidad.bajo),
            ),
            PastillaFiltro(
              texto: 'Agotados ($agotados)',
              seleccionada: nivel == NivelDisponibilidad.agotado,
              alTocar: () =>
                  setState(() => _nivel = NivelDisponibilidad.agotado),
            ),
          ],
        ),
      ),
      const SliverToBoxAdapter(child: SizedBox(height: 16)),
      if (filtrados.isEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 48),
            child: EstadoAviso(
              icono: Icons.search_off_rounded,
              titulo: 'Ningún producto coincide',
              mensaje: 'Prueba con otra palabra o quita los filtros.',
              accion: OutlinedButton(
                onPressed: () => setState(() {
                  _busqueda.clear();
                  _nivel = null;
                }),
                child: const Text('Quitar filtros'),
              ),
            ),
          ),
        )
      else if (enTabla)
        _tabla(filtrados, esAdmin: esAdmin, amplia: ancho >= 820)
      else
        SliverList.separated(
          itemCount: filtrados.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, indice) {
            final producto = filtrados[indice];
            return _TarjetaDisponibilidad(
              producto: producto,
              alActualizar: esAdmin ? () => _actualizar(producto) : null,
            );
          },
        ),
    ];
  }

  Widget _tabla(
    List<Producto> productos, {
    required bool esAdmin,
    required bool amplia,
  }) {
    return SliverTablaPanel(
      columnas: [
        const ColumnaTabla('Producto', flex: 3),
        const ColumnaTabla('Ofreces', ancho: 110, aLaDerecha: true),
        const ColumnaTabla('Reservado', ancho: 90, aLaDerecha: true),
        const ColumnaTabla('Disponible', ancho: 90, aLaDerecha: true),
        if (amplia) const ColumnaTabla('Nivel', ancho: 150),
        if (esAdmin) const ColumnaTabla('', ancho: 116, aLaDerecha: true),
      ],
      cantidadFilas: productos.length,
      celdasDeFila: (context, indice) {
        final producto = productos[indice];
        final color = _colorDe(producto);
        return [
          DosLineas(producto.nombre, _unidadDe(producto)),
          Text('${producto.stockFisico}'),
          Text('${producto.stockComprometido}'),
          Text(
            '${producto.stockDisponible}',
            style: TextStyle(fontWeight: FontWeight.w600, color: color),
          ),
          if (amplia) _Nivel(producto),
          if (esAdmin)
            TextButton(
              onPressed: () => _actualizar(producto),
              child: const Text('Actualizar'),
            ),
        ];
      },
    );
  }
}

Color _colorDe(Producto producto) => switch (nivelDe(producto)) {
  NivelDisponibilidad.agotado => ColoresPanel.peligro500,
  NivelDisponibilidad.bajo => ColoresPanel.aviso500,
  NivelDisponibilidad.normal => ColoresPanel.acento500,
};

String _unidadDe(Producto producto) => producto.activo
    ? 'En ${pluralDe(producto.unidadBase)}'
    : 'En ${pluralDe(producto.unidadBase)} · oculto a clientes';

/// Cuánto queda frente a lo que se ofrece: una barra, o "Agotado".
class _Nivel extends StatelessWidget {
  const _Nivel(this.producto);

  final Producto producto;

  @override
  Widget build(BuildContext context) {
    if (producto.stockDisponible <= 0) {
      return const Text(
        'Agotado',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: ColoresPanel.peligro500,
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: LinearProgressIndicator(
        value: proporcionDisponible(producto),
        minHeight: 6,
        color: _colorDe(producto),
        backgroundColor: ColoresPanel.neutro100,
        semanticsLabel: 'Disponible de ${producto.nombre}',
      ),
    );
  }
}

/// Un producto como tarjeta, para celular: el nombre primero y debajo lo
/// que se ofrece, lo reservado y lo que queda.
class _TarjetaDisponibilidad extends StatelessWidget {
  const _TarjetaDisponibilidad({
    required this.producto,
    required this.alActualizar,
  });

  final Producto producto;

  /// Null para el vendedor.
  final VoidCallback? alActualizar;

  @override
  Widget build(BuildContext context) {
    final alActualizar = this.alActualizar;
    return TarjetaFila(
      alTocar: alActualizar,
      relleno: const EdgeInsets.fromLTRB(14, 8, 6, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: DosLineas(producto.nombre, _unidadDe(producto)),
                ),
              ),
              if (alActualizar != null)
                TextButton(
                  onPressed: alActualizar,
                  child: const Text('Actualizar'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: DatoFila('Ofreces', Text('${producto.stockFisico}')),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DatoFila(
                    'Reservado',
                    Text('${producto.stockComprometido}'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DatoFila(
                    'Disponible',
                    Text(
                      '${producto.stockDisponible}',
                      style: TextStyle(color: _colorDe(producto)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: _Nivel(producto),
          ),
        ],
      ),
    );
  }
}
