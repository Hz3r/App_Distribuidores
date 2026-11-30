import 'dart:typed_data';

import 'package:core/core.dart';

import '../../../shared/imagenes.dart';

/// Datos editables de un producto (lo que el formulario manda a guardar).
class DatosProducto {
  const DatosProducto({
    required this.nombre,
    required this.unidadBase,
    this.categoriaId,
    this.marca,
    this.sku,
    this.descripcion,
    this.imagenUrl,
    this.activo = true,
  });

  final String nombre;

  /// En qué se cuenta la disponibilidad: `botella`, `unidad`, `kg`...
  final String unidadBase;
  final String? categoriaId;
  final String? marca;
  final String? sku;
  final String? descripcion;

  /// URL pública de la foto en el bucket `catalogo`, o null si no tiene.
  final String? imagenUrl;
  final bool activo;

  /// Los mismos datos con otra foto.
  DatosProducto conImagen(String? url) => DatosProducto(
    nombre: nombre,
    unidadBase: unidadBase,
    categoriaId: categoriaId,
    marca: marca,
    sku: sku,
    descripcion: descripcion,
    imagenUrl: url,
    activo: activo,
  );
}

/// Cambios a una categoría. Null = no tocar ese dato.
class CambioCategoria {
  const CambioCategoria(this.id, {this.nombre, this.orden, this.activo});

  final String id;
  final String? nombre;
  final int? orden;
  final bool? activo;

  bool get vacio => nombre == null && orden == null && activo == null;
}

/// Un precio por cantidad: desde [cantidadMinima] se cobra
/// [precioCentimos] por unidad de la presentación. [id] nulo = tramo nuevo.
class DatosTramo {
  const DatosTramo({
    required this.cantidadMinima,
    required this.precioCentimos,
    this.id,
  });

  final String? id;
  final int cantidadMinima;
  final int precioCentimos;
}

/// Datos editables de una presentación. [id] nulo = presentación nueva.
class DatosPresentacion {
  const DatosPresentacion({
    required this.nombre,
    required this.factor,
    required this.precioBaseCentimos,
    this.id,
    this.activo = true,
    this.tramos,
  });

  final String? id;
  final String nombre;

  /// Cuántas unidades base trae (una caja x12 → 12).
  final int factor;
  final int precioBaseCentimos;
  final bool activo;

  /// Precios por cantidad como deben quedar. Null = no tocarlos.
  final List<DatosTramo>? tramos;
}

/// Por qué falló una operación del catálogo. La pantalla decide el mensaje.
enum MotivoErrorCatalogo {
  /// Ya existe otro producto con ese SKU.
  skuRepetido,

  /// La nueva cantidad queda por debajo de lo reservado en pedidos.
  stockBajoReservado,

  /// El rol no puede hacer el cambio (por ejemplo, un vendedor).
  sinPermiso,

  /// Dato que la base de datos rechazó.
  datoInvalido,

  /// Red, servicio caído u otro fallo.
  desconocido,
}

class ErrorCatalogo implements Exception {
  const ErrorCatalogo(this.motivo);

  final MotivoErrorCatalogo motivo;

  @override
  String toString() => 'ErrorCatalogo(${motivo.name})';
}

/// Lectura y escritura del catálogo de un distribuidor. Las operaciones que
/// fallan lanzan [ErrorCatalogo].
abstract interface class CatalogoRepositorio {
  /// Categorías del distribuidor, por `orden` y nombre.
  Future<List<Categoria>> listarCategorias(String distribuidorId);

  /// Productos (activos o no) con sus presentaciones por `orden`.
  Future<List<Producto>> listarProductos(String distribuidorId);

  /// Crea una categoría al final de la lista ([orden]).
  Future<Categoria> crearCategoria(
    String distribuidorId,
    String nombre, {
    int orden = 0,
  });

  /// Cambia nombre, orden o visibilidad de una categoría.
  Future<void> actualizarCategoria(CambioCategoria cambio);

  /// Sube la foto de un producto a `catalogo/<distribuidorId>/productos/` y
  /// devuelve su URL pública. Cada subida usa un nombre nuevo, así la app no
  /// muestra una copia vieja guardada en caché.
  Future<String> subirFoto(
    String distribuidorId,
    Uint8List bytes,
    TipoImagen tipo,
  );

  /// Borra un archivo del bucket `catalogo` (ruta dentro del bucket).
  Future<void> borrarArchivo(String ruta);

  /// Devuelve el id del producto creado. Nace con disponibilidad 0.
  Future<String> crearProducto(String distribuidorId, DatosProducto datos);

  Future<void> actualizarProducto(String productoId, DatosProducto datos);

  /// Muestra u oculta el producto a los clientes.
  Future<void> cambiarActivoProducto(String productoId, {required bool activo});

  /// Devuelve el id de la presentación creada.
  Future<String> crearPresentacion({
    required String distribuidorId,
    required String productoId,
    required DatosPresentacion datos,
    required int orden,
  });

  Future<void> crearPrecioVolumen({
    required String distribuidorId,
    required String presentacionId,
    required int cantidadMinima,
    required int precioCentimos,
  });

  Future<void> actualizarPrecioVolumen(
    String id, {
    required int cantidadMinima,
    required int precioCentimos,
  });

  /// Los precios por cantidad sí se borran (contrato, módulo 2).
  Future<void> borrarPrecioVolumen(String id);

  /// `datos.id` es obligatorio.
  Future<void> actualizarPresentacion(DatosPresentacion datos, int orden);

  /// `registrar_movimiento_stock`: `ingreso` (cantidad > 0) o `ajuste`
  /// (diferencia con signo, distinta de 0), en unidades base.
  Future<void> registrarMovimiento({
    required String productoId,
    required TipoMovimientoStock tipo,
    required int cantidad,
    String? nota,
  });
}

/// Carpeta del bucket `catalogo` con las fotos de productos de un
/// distribuidor.
String carpetaFotos(String distribuidorId) => '$distribuidorId/productos/';
