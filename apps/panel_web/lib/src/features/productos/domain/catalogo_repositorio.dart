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
    this.aceptaCredito = true,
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

  /// Si es `false`, el producto solo se vende al contado (contrato,
  /// migración 9).
  final bool aceptaCredito;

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
    aceptaCredito: aceptaCredito,
  );
}

/// Cambios a una categoría. Null = no tocar ese dato.
class CambioCategoria {
  const CambioCategoria(
    this.id, {
    this.nombre,
    this.orden,
    this.activo,
    this.foto = const MantenerImagen(),
  });

  final String id;
  final String? nombre;
  final int? orden;
  final bool? activo;

  /// Qué hacer con su foto.
  final CambioImagen foto;

  bool get vacio =>
      nombre == null &&
      orden == null &&
      activo == null &&
      foto is MantenerImagen;
}

/// Una categoría por crear: su nombre, su posición y, si se eligió, su foto
/// (ya ajustada al cuadro, todavía sin subir).
class NuevaCategoria {
  const NuevaCategoria(this.nombre, this.orden, {this.foto});

  final String nombre;
  final int orden;
  final Uint8List? foto;
}

/// Datos editables de una presentación. [id] nulo = presentación nueva.
class DatosPresentacion {
  const DatosPresentacion({
    required this.nombre,
    required this.factor,
    required this.precioBaseCentimos,
    this.id,
    this.activo = true,
  });

  final String? id;
  final String nombre;

  /// Cuántas unidades base trae (una caja x12 → 12).
  final int factor;
  final int precioBaseCentimos;
  final bool activo;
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

  /// Crea una categoría al final de la lista ([orden]), con su foto si
  /// viene [imagenUrl].
  Future<Categoria> crearCategoria(
    String distribuidorId,
    String nombre, {
    int orden = 0,
    String? imagenUrl,
  });

  /// Cambia nombre, orden o visibilidad de una categoría. Si `cambio.foto`
  /// no es [MantenerImagen], guarda también [imagenUrl] (null la quita).
  Future<void> actualizarCategoria(CambioCategoria cambio, {String? imagenUrl});

  /// Sube una foto a [carpeta] del bucket `catalogo` (por defecto, la de
  /// productos: `<distribuidorId>/productos/`) y devuelve su URL pública.
  /// Cada subida usa un nombre nuevo, así la app no muestra una copia vieja
  /// guardada en caché.
  Future<String> subirFoto(
    String distribuidorId,
    Uint8List bytes,
    TipoImagen tipo, {
    String? carpeta,
  });

  /// Borra un archivo del bucket `catalogo` (ruta dentro del bucket).
  Future<void> borrarArchivo(String ruta);

  /// Devuelve el id del producto creado. Nace con disponibilidad 0.
  Future<String> crearProducto(String distribuidorId, DatosProducto datos);

  Future<void> actualizarProducto(String productoId, DatosProducto datos);

  /// Muestra u oculta el producto a los clientes.
  Future<void> cambiarActivoProducto(String productoId, {required bool activo});

  Future<void> crearPresentacion({
    required String distribuidorId,
    required String productoId,
    required DatosPresentacion datos,
    required int orden,
  });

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

/// Carpeta del bucket `catalogo` con las fotos de las categorías de un
/// distribuidor (contrato, migración 8).
String carpetaCategorias(String distribuidorId) =>
    '$distribuidorId/categorias/';
