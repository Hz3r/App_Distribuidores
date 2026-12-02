import 'package:core/core.dart';

import '../../catalogo/domain/catalogo.dart';
import '../../catalogo/domain/disponibilidad.dart';
import '../../catalogo/domain/precios.dart';
import 'carrito.dart';

/// Qué le pasa a una línea del carrito que impide pedirla tal cual.
enum ProblemaLinea {
  /// La presentación ya no está en el catálogo (inactiva, producto inactivo,
  /// categoría inactiva u oculta).
  noDisponible,

  /// La cantidad supera lo que se puede pedir (incluso si no queda stock).
  excedeStock,
}

/// Una línea del carrito cruzada con el catálogo. Lógica pura.
class LineaCarrito {
  const LineaCarrito({
    required this.presentacionId,
    required this.producto,
    required this.presentacion,
    required this.cantidad,
    required this.disponible,
    required this.precioUnitarioCentimos,
    required this.subtotalCentimos,
    required this.problema,
  });

  final String presentacionId;

  /// `null` si [problema] es [ProblemaLinea.noDisponible].
  final Producto? producto;

  /// `null` si [problema] es [ProblemaLinea.noDisponible].
  final Presentacion? presentacion;
  final int cantidad;

  /// Máximo que el carrito puede tener de la presentación
  /// ([disponibleEnCarrito]); 0 si no está disponible.
  final int disponible;

  /// Precio por unidad para [cantidad]; 0 si no está disponible.
  final int precioUnitarioCentimos;

  /// [precioUnitarioCentimos] × [cantidad]; 0 si no está disponible.
  final int subtotalCentimos;
  final ProblemaLinea? problema;
}

/// El carrito listo para mostrar: líneas, unidades y total.
class ResumenCarrito {
  const ResumenCarrito({
    required this.lineas,
    required this.unidades,
    required this.totalCentimos,
  });

  /// Por nombre de producto y luego de presentación; las no disponibles, al
  /// final.
  final List<LineaCarrito> lineas;

  /// Suma de las cantidades de las líneas que siguen disponibles.
  final int unidades;

  /// Suma de los subtotales.
  final int totalCentimos;

  bool get tieneProblemas => lineas.any((l) => l.problema != null);
  bool get vacio => lineas.isEmpty;

  /// Nombres de los productos del carrito que solo se venden al contado
  /// (`acepta_credito = false`), sin repetir y en el orden de [lineas]. Con
  /// alguno, el pedido no puede ir a crédito.
  List<String> get productosSoloContado => {
    for (final linea in lineas)
      if (linea.producto case final producto? when !producto.aceptaCredito)
        producto.nombre,
  }.toList();
}

/// Las presentaciones que están en el catálogo, por id, con su producto: la
/// presentación activa de un producto activo y de una categoría activa (o sin
/// categoría), igual que [productosDelCatalogo].
Map<String, (Producto, Presentacion)> presentacionesEnCatalogo(
  Catalogo catalogo,
) {
  final categoriasActivas = {for (final c in catalogo.categorias) c.id};
  final enCatalogo = <String, (Producto, Presentacion)>{};
  for (final producto in catalogo.productos) {
    if (!producto.activo) continue;
    final categoriaId = producto.categoriaId;
    if (categoriaId != null && !categoriasActivas.contains(categoriaId)) {
      continue;
    }
    for (final presentacion in producto.presentaciones) {
      if (!presentacion.activo) continue;
      enCatalogo[presentacion.id] = (producto, presentacion);
    }
  }
  return enCatalogo;
}

/// Cruza [carrito] con [catalogo] (ver [presentacionesEnCatalogo]).
ResumenCarrito resumirCarrito(Catalogo catalogo, Carrito carrito) {
  final enCatalogo = presentacionesEnCatalogo(catalogo);

  final lineas = <LineaCarrito>[];
  var unidades = 0;
  var total = 0;
  for (final MapEntry(key: id, value: cantidad) in carrito.cantidades.entries) {
    final hallada = enCatalogo[id];
    if (hallada == null) {
      lineas.add(
        LineaCarrito(
          presentacionId: id,
          producto: null,
          presentacion: null,
          cantidad: cantidad,
          disponible: 0,
          precioUnitarioCentimos: 0,
          subtotalCentimos: 0,
          problema: ProblemaLinea.noDisponible,
        ),
      );
      continue;
    }
    final (producto, presentacion) = hallada;
    final disponible = disponibleEnCarrito(
      producto: producto,
      presentacion: presentacion,
      carrito: carrito,
    );
    final precio = precioUnitario(
      precioBase: presentacion.precioBaseCentimos,
      precioLista: catalogo.preciosLista[id],
      preciosVolumen: presentacion.preciosVolumen,
      cantidad: cantidad,
    );
    final subtotal = precio * cantidad;
    unidades += cantidad;
    total += subtotal;
    lineas.add(
      LineaCarrito(
        presentacionId: id,
        producto: producto,
        presentacion: presentacion,
        cantidad: cantidad,
        disponible: disponible,
        precioUnitarioCentimos: precio,
        subtotalCentimos: subtotal,
        problema: cantidad > disponible ? ProblemaLinea.excedeStock : null,
      ),
    );
  }

  lineas.sort((a, b) {
    final pa = a.producto;
    final pb = b.producto;
    if (pa == null || pb == null) {
      if (pa == null && pb == null) {
        return a.presentacionId.compareTo(b.presentacionId);
      }
      return pa == null ? 1 : -1;
    }
    final porProducto = compararTexto(pa.nombre, pb.nombre);
    if (porProducto != 0) return porProducto;
    final porPresentacion = compararTexto(
      a.presentacion!.nombre,
      b.presentacion!.nombre,
    );
    return porPresentacion != 0
        ? porPresentacion
        : a.presentacionId.compareTo(b.presentacionId);
  });

  return ResumenCarrito(
    lineas: List.unmodifiable(lineas),
    unidades: unidades,
    totalCentimos: total,
  );
}
