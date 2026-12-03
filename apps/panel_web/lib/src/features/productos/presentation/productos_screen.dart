import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/tema_panel.dart';
import '../../../shared/formato.dart';
import '../../../shared/widgets/estados.dart';
import '../../../shared/widgets/pagina_panel.dart';
import '../../../shared/widgets/pastillas_filtro.dart';
import '../../../shared/widgets/tabla_panel.dart';
import '../../../shared/widgets/tarjeta_fila.dart';
import '../../disponibilidad/domain/disponibilidad.dart';
import '../../sesion/presentation/control_acceso.dart';
import '../domain/filtro_productos.dart';
import 'catalogo_providers.dart';
import 'categorias_dialogo.dart';
import 'producto_formulario.dart';

/// Catálogo del distribuidor: lo que sus clientes ven en la app.
class ProductosScreen extends ConsumerStatefulWidget {
  const ProductosScreen({super.key});

  @override
  ConsumerState<ProductosScreen> createState() => _ProductosScreenState();
}

class _ProductosScreenState extends ConsumerState<ProductosScreen> {
  /// Desde este ancho la lista es una tabla; por debajo, tarjetas.
  static const _anchoTabla = 640.0;

  final _busqueda = TextEditingController();
  String? _categoriaId;

  @override
  void dispose() {
    _busqueda.dispose();
    super.dispose();
  }

  void _limpiarFiltros() {
    setState(() {
      _busqueda.clear();
      _categoriaId = null;
    });
  }

  Future<void> _abrirFormulario([Producto? producto]) async {
    final guardado = await ProductoFormulario.mostrar(context, producto);
    if (guardado == true && mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(
            producto == null ? 'Producto creado.' : 'Cambios guardados.',
          ),
        ),
      );
    }
  }

  Future<void> _cambiarVisible(Producto producto, bool visible) async {
    final avisos = ScaffoldMessenger.maybeOf(context);
    try {
      await ref
          .read(accionesCatalogoProvider)
          .cambiarVisible(producto, visible: visible);
    } catch (e) {
      avisos?.showSnackBar(SnackBar(content: Text(mensajeDe(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final consulta = ref.watch(productosProvider);
    final categorias =
        ref.watch(categoriasProvider).value ?? const <Categoria>[];
    final esAdmin =
        ref.watch(membresiaActivaProvider)?.rol == RolMembresia.admin;
    final productos = consulta.value;

    // Sin productos (cargando, error o catálogo vacío): solo el aviso.
    final Widget? aviso;
    if (productos == null) {
      aviso = consulta.hasError
          ? EstadoAviso.error(
              alReintentar: () => ref.invalidate(productosProvider),
            )
          : const EstadoCarga();
    } else if (productos.isEmpty) {
      aviso = EstadoAviso(
        icono: Icons.sell_outlined,
        titulo: 'Aún no tienes productos',
        mensaje: esAdmin
            ? 'Crea el primero para que tus clientes puedan pedirlo desde la '
                  'app.'
            : 'El administrador todavía no cargó el catálogo.',
        accion: esAdmin
            ? FilledButton.icon(
                onPressed: _abrirFormulario,
                icon: const Icon(Icons.add),
                label: const Text('Nuevo producto'),
              )
            : null,
      );
    } else {
      aviso = null;
    }

    final nombreCategoria = {for (final c in categorias) c.id: c.nombre};
    final filtrados = productos == null
        ? const <Producto>[]
        : filtrarProductos(
            productos,
            busqueda: _busqueda.text,
            categoriaId: _categoriaId,
          );

    return PaginaDeslizable(
      titulo: 'Productos',
      descripcion: productos == null || productos.isEmpty
          ? 'Lo que ven tus clientes en la app.'
          : '${productos.length} en tu catálogo · lo que ven tus clientes en '
                'la app.',
      acciones: [
        if (esAdmin && productos != null)
          OutlinedButton.icon(
            onPressed: () => CategoriasDialogo.mostrar(context),
            icon: const Icon(Icons.low_priority_rounded, size: 18),
            label: const Text('Categorías'),
          ),
        if (esAdmin && productos != null && productos.isNotEmpty)
          FilledButton.icon(
            onPressed: _abrirFormulario,
            icon: const Icon(Icons.add),
            label: const Text('Nuevo producto'),
          ),
      ],
      contenido: (context, ancho) {
        if (productos == null || aviso != null) {
          return [SliverFillRemaining(hasScrollBody: false, child: aviso)];
        }
        final enTabla = ancho >= _anchoTabla;
        final buscador = TextField(
          controller: _busqueda,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: 'Buscar por nombre, marca o SKU',
            prefixIcon: Icon(Icons.search),
            isDense: true,
          ),
        );
        return [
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
                  seleccionada: _categoriaId == null,
                  alTocar: () => setState(() => _categoriaId = null),
                ),
                for (final categoria in categorias)
                  PastillaFiltro(
                    texto: categoria.nombre,
                    seleccionada: _categoriaId == categoria.id,
                    alTocar: () => setState(() => _categoriaId = categoria.id),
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
                    onPressed: _limpiarFiltros,
                    child: const Text('Quitar filtros'),
                  ),
                ),
              ),
            )
          else if (enTabla)
            _tabla(
              filtrados,
              nombreCategoria,
              esAdmin: esAdmin,
              amplia: ancho >= 820,
            )
          else
            SliverList.separated(
              itemCount: filtrados.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, indice) {
                final producto = filtrados[indice];
                return _TarjetaProducto(
                  producto: producto,
                  categoria:
                      nombreCategoria[producto.categoriaId] ?? 'Sin categoría',
                  alEditar: esAdmin ? () => _abrirFormulario(producto) : null,
                  alCambiarVisible: esAdmin
                      ? (valor) => _cambiarVisible(producto, valor)
                      : null,
                );
              },
            ),
        ];
      },
    );
  }

  Widget _tabla(
    List<Producto> productos,
    Map<String, String> nombreCategoria, {
    required bool esAdmin,
    required bool amplia,
  }) {
    return SliverTablaPanel(
      columnas: [
        const ColumnaTabla('Producto', flex: 4),
        if (amplia) const ColumnaTabla('Categoría', ancho: 130),
        if (amplia) const ColumnaTabla('Precio base', ancho: 190),
        const ColumnaTabla('Disponible', ancho: 120, aLaDerecha: true),
        const ColumnaTabla('Visible', ancho: 64),
        if (esAdmin) const ColumnaTabla('', ancho: 40),
      ],
      cantidadFilas: productos.length,
      celdasDeFila: (context, indice) {
        final producto = productos[indice];
        return [
          _CeldaProducto(producto),
          if (amplia)
            Text(
              nombreCategoria[producto.categoriaId] ?? 'Sin categoría',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          if (amplia) _CeldaPrecio(producto),
          _CeldaDisponible(producto),
          if (esAdmin)
            Switch(
              value: producto.activo,
              onChanged: (valor) => _cambiarVisible(producto, valor),
            )
          else
            Text(producto.activo ? 'Sí' : 'No'),
          if (esAdmin)
            IconButton(
              tooltip: 'Editar ${producto.nombre}',
              onPressed: () => _abrirFormulario(producto),
              icon: const Icon(Icons.edit_outlined, size: 20),
            ),
        ];
      },
    );
  }
}

/// Un producto como tarjeta, para celular: el nombre primero y debajo el
/// precio, lo disponible y si se ve en la app. Tocarla abre el formulario.
class _TarjetaProducto extends StatelessWidget {
  const _TarjetaProducto({
    required this.producto,
    required this.categoria,
    required this.alEditar,
    required this.alCambiarVisible,
  });

  final Producto producto;
  final String categoria;

  /// Null para el vendedor: ve el catálogo, no lo cambia.
  final VoidCallback? alEditar;
  final ValueChanged<bool>? alCambiarVisible;

  @override
  Widget build(BuildContext context) {
    final alCambiar = alCambiarVisible;
    return TarjetaFila(
      alTocar: alEditar,
      relleno: const EdgeInsets.fromLTRB(14, 10, 10, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: _CeldaProducto(producto)),
              const SizedBox(width: 8),
              if (alCambiar != null)
                Tooltip(
                  message: producto.activo
                      ? 'Visible en la app'
                      : 'Oculto en la app',
                  child: Switch(value: producto.activo, onChanged: alCambiar),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Text(
                    producto.activo ? 'Visible' : 'Oculto',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: ColoresPanel.neutro500,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 5,
                  child: DatoFila('Precio base', _CeldaPrecio(producto)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 4,
                  child: DatoFila('Disponible', _CeldaDisponible(producto)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: DatoFila('Categoría', Text(categoria)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CeldaProducto extends StatelessWidget {
  const _CeldaProducto(this.producto);

  final Producto producto;

  @override
  Widget build(BuildContext context) {
    final paleta = PaletaPanel.de(context);
    final detalle = [
      ?producto.marca,
      if (producto.sku case final sku?) 'SKU $sku',
      if (!producto.aceptaCredito) 'Solo contado',
    ].join(' · ');

    final icono = Icon(
      Icons.inventory_2_outlined,
      size: 18,
      color: paleta.primarioTexto,
    );
    final foto = producto.imagenUrl;
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: paleta.primario50,
            borderRadius: BorderRadius.circular(10),
          ),
          clipBehavior: Clip.antiAlias,
          child: foto == null
              ? Center(child: icono)
              : Image.network(
                  foto,
                  fit: BoxFit.cover,
                  semanticLabel: 'Foto de ${producto.nombre}',
                  // Si no carga, el ícono de siempre.
                  errorBuilder: (_, _, _) => Center(child: icono),
                ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                producto.nombre,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: ColoresPanel.neutro900,
                ),
              ),
              if (detalle.isNotEmpty)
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
      ],
    );
  }
}

class _CeldaPrecio extends StatelessWidget {
  const _CeldaPrecio(this.producto);

  final Producto producto;

  @override
  Widget build(BuildContext context) {
    final activas = [
      for (final p in producto.presentaciones)
        if (p.activo) p,
    ];
    if (activas.isEmpty) {
      return const Text(
        'Sin presentaciones',
        style: TextStyle(color: ColoresPanel.aviso500),
      );
    }
    final primera = activas.first;
    final otras = activas.length - 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${primera.nombre} · ${primera.precioBaseCentimos.formatoSoles}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        if (otras > 0)
          Text(
            otras == 1 ? '+1 presentación' : '+$otras presentaciones',
            style: const TextStyle(fontSize: 12, color: ColoresPanel.neutro500),
          ),
      ],
    );
  }
}

class _CeldaDisponible extends StatelessWidget {
  const _CeldaDisponible(this.producto);

  final Producto producto;

  @override
  Widget build(BuildContext context) {
    final color = switch (nivelDe(producto)) {
      NivelDisponibilidad.agotado => ColoresPanel.peligro500,
      NivelDisponibilidad.bajo => ColoresPanel.aviso500,
      NivelDisponibilidad.normal => ColoresPanel.neutro900,
    };
    return Text(
      producto.stockDisponible <= 0
          ? 'Agotado'
          : cantidadConUnidad(producto.stockDisponible, producto.unidadBase),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(fontWeight: FontWeight.w600, color: color),
    );
  }
}
