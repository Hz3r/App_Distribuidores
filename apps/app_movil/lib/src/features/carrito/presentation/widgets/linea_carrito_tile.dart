import 'package:core/core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../shared/tema_app.dart';
import '../../../catalogo/presentation/widgets/imagen_producto.dart';
import '../../domain/lineas_carrito.dart';

/// Una línea del carrito: producto, presentación, precio, subtotal y el
/// selector de cantidad. Si tiene un problema, lo dice y ofrece "Quitar" o
/// "Ajustar a N". Un callback nulo deja el control deshabilitado.
class LineaCarritoTile extends StatelessWidget {
  const LineaCarritoTile({
    required this.linea,
    required this.alSumar,
    required this.alRestar,
    required this.alQuitar,
    required this.alAjustar,
    super.key,
  });

  final LineaCarrito linea;

  /// Sube la cantidad; `null` si no se puede (tope o carrito bloqueado).
  final VoidCallback? alSumar;

  /// Baja la cantidad (en 1 quita la línea); `null` si el carrito está
  /// bloqueado.
  final VoidCallback? alRestar;

  /// Quita la línea; `null` si el carrito está bloqueado.
  final VoidCallback? alQuitar;

  /// Deja la cantidad en lo disponible; `null` si el carrito está
  /// bloqueado.
  final VoidCallback? alAjustar;

  /// Texto con la cantidad de la línea.
  static ValueKey<String> claveCantidad(String presentacionId) =>
      ValueKey('cantidad-$presentacionId');

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final producto = linea.producto;
    final presentacion = linea.presentacion;
    final problema = linea.problema;
    final noDisponible = problema == ProblemaLinea.noDisponible;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color: problema == null ? ColoresApp.borde : ColoresApp.error,
        ),
        borderRadius: BorderRadius.circular(radioApp),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox.square(
                dimension: 64,
                child: ImagenProducto(url: producto?.imagenUrl),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      producto?.nombre ?? 'Producto no disponible',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textos.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (presentacion != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        '${presentacion.nombre} · '
                        '${linea.precioUnitarioCentimos.formatoSoles} c/u',
                        style: textos.bodyMedium?.copyWith(
                          color: ColoresApp.textoSuave,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  noDisponible ? '' : linea.subtotalCentimos.formatoSoles,
                  style: textos.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: ColoresApp.texto,
                  ),
                ),
              ),
              if (!noDisponible)
                _SelectorCantidad(
                  presentacionId: linea.presentacionId,
                  cantidad: linea.cantidad,
                  alRestar: alRestar,
                  alSumar: alSumar,
                ),
            ],
          ),
          if (problema != null) ...[
            const SizedBox(height: 4),
            _Problema(linea: linea, alQuitar: alQuitar, alAjustar: alAjustar),
          ],
        ],
      ),
    );
  }
}

class _Problema extends StatelessWidget {
  const _Problema({
    required this.linea,
    required this.alQuitar,
    required this.alAjustar,
  });

  final LineaCarrito linea;
  final VoidCallback? alQuitar;
  final VoidCallback? alAjustar;

  @override
  Widget build(BuildContext context) {
    final String mensaje;
    final String accion;
    final VoidCallback? alAccion;
    if (linea.problema == ProblemaLinea.noDisponible) {
      mensaje = 'Ya no está disponible';
      accion = 'Quitar';
      alAccion = alQuitar;
    } else if (linea.disponible <= 0) {
      mensaje = 'Sin stock por ahora';
      accion = 'Quitar';
      alAccion = alQuitar;
    } else {
      mensaje = 'Solo quedan ${linea.disponible}';
      accion = 'Ajustar a ${linea.disponible}';
      alAccion = alAjustar;
    }
    return Row(
      children: [
        Expanded(
          child: Text(
            mensaje,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: ColoresApp.error,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        TextButton(onPressed: alAccion, child: Text(accion)),
      ],
    );
  }
}

/// Píldora con "−", la cantidad y "+".
class _SelectorCantidad extends StatelessWidget {
  const _SelectorCantidad({
    required this.presentacionId,
    required this.cantidad,
    required this.alRestar,
    required this.alSumar,
  });

  final String presentacionId;
  final int cantidad;
  final VoidCallback? alRestar;
  final VoidCallback? alSumar;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: ColoresApp.borde),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Restar uno',
            onPressed: alRestar,
            icon: const Icon(Icons.remove),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 28),
            child: Text(
              '$cantidad',
              key: LineaCarritoTile.claveCantidad(presentacionId),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
          IconButton.filled(
            tooltip: 'Sumar uno',
            onPressed: alSumar,
            style: IconButton.styleFrom(
              backgroundColor: context.marca.primario,
              foregroundColor: context.marca.sobrePrimario,
              disabledBackgroundColor: context.marca.suave,
              disabledForegroundColor: context.marca.texto.withValues(
                alpha: 0.45,
              ),
            ),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
    );
  }
}
