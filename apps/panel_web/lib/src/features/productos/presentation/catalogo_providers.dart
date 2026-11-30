import 'dart:developer' as developer;

import 'package:core/core.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../shared/imagenes.dart';
import '../../sesion/presentation/control_acceso.dart';
import '../../../shared/formato.dart';
import '../data/archivos_importacion_navegador.dart';
import '../data/catalogo_repositorio_supabase.dart';
import '../domain/archivos_importacion.dart';
import '../domain/catalogo_repositorio.dart';
import '../domain/guardar_producto.dart' as dominio;
import '../domain/importar_productos.dart';

part 'catalogo_providers.g.dart';

/// Repositorio inyectable; las pruebas lo reemplazan con un doble. Único
/// lugar de `presentation` que construye la implementación de `data`.
@Riverpod(keepAlive: true)
CatalogoRepositorio catalogoRepositorio(Ref ref) =>
    CatalogoRepositorioSupabase(supabase);

/// Archivos de la importación (elegir el Excel, bajar la plantilla).
@Riverpod(keepAlive: true)
ArchivosImportacion archivosImportacion(Ref ref) =>
    const ArchivosImportacionNavegador();

/// Cómo terminó una importación.
class ResultadoImportacion {
  const ResultadoImportacion({
    required this.creados,
    required this.actualizados,
    required this.fallidos,
  });

  final int creados;
  final int actualizados;

  /// Productos que no se pudieron guardar, con el motivo.
  final List<(String, String)> fallidos;
}

/// Categorías del distribuidor activo.
@riverpod
Future<List<Categoria>> categorias(Ref ref) async {
  final membresia = ref.watch(membresiaActivaProvider);
  if (membresia == null) return const [];
  return ref
      .watch(catalogoRepositorioProvider)
      .listarCategorias(membresia.distribuidorId);
}

/// Productos del distribuidor activo, con sus presentaciones. Lo comparten
/// Productos y Disponibilidad.
@riverpod
Future<List<Producto>> productos(Ref ref) async {
  final membresia = ref.watch(membresiaActivaProvider);
  if (membresia == null) return const [];
  return ref
      .watch(catalogoRepositorioProvider)
      .listarProductos(membresia.distribuidorId);
}

/// Escrituras del catálogo. Cada una vuelve a leer lo que cambió. Lanzan
/// [ErrorCatalogo]; la pantalla lo convierte en mensaje con [mensajeDe].
///
/// `keepAlive`: las pantallas lo leen sin escucharlo y sus métodos siguen
/// usando el `ref` después de esperar a la red.
@Riverpod(keepAlive: true)
AccionesCatalogo accionesCatalogo(Ref ref) => AccionesCatalogo(ref);

class AccionesCatalogo {
  AccionesCatalogo(this._ref);

  final Ref _ref;

  CatalogoRepositorio get _repositorio =>
      _ref.read(catalogoRepositorioProvider);

  String get _distribuidorId {
    final membresia = _ref.read(membresiaActivaProvider);
    if (membresia == null) {
      throw const ErrorCatalogo(MotivoErrorCatalogo.sinPermiso);
    }
    return membresia.distribuidorId;
  }

  /// Crea la categoría al final de la lista.
  Future<Categoria> crearCategoria(String nombre) async {
    final existentes = _ref.read(categoriasProvider).value ?? const [];
    final ultimo = existentes.fold<int>(
      -1,
      (mayor, c) => c.orden > mayor ? c.orden : mayor,
    );
    final categoria = await _repositorio.crearCategoria(
      _distribuidorId,
      nombre.trim(),
      orden: ultimo + 1,
    );
    _ref.invalidate(categoriasProvider);
    return categoria;
  }

  /// Aplica los cambios de nombre, orden y visibilidad y crea las [nuevas]
  /// (nombre, orden), una por una. Si
  /// falla a mitad, lo ya guardado queda; igual se vuelve a leer la lista.
  Future<void> guardarCategorias(
    List<CambioCategoria> cambios, {
    List<(String, int)> nuevas = const [],
  }) async {
    final distribuidorId = _distribuidorId;
    try {
      for (final cambio in cambios) {
        if (!cambio.vacio) await _repositorio.actualizarCategoria(cambio);
      }
      for (final (nombre, orden) in nuevas) {
        await _repositorio.crearCategoria(
          distribuidorId,
          nombre.trim(),
          orden: orden,
        );
      }
    } finally {
      _ref
        ..invalidate(categoriasProvider)
        // Ocultar una categoría cambia lo que ven los clientes.
        ..invalidate(productosProvider);
    }
  }

  /// Guarda el producto con sus presentaciones y su [foto]. Una foto nueva
  /// se sube primero; al terminar bien se borra la anterior (si la subió el
  /// panel). Si el guardado falla, la foto recién subida queda en el bucket
  /// sin usar: el guardado no es atómico y no se sabe si el producto ya la
  /// tomó.
  Future<void> guardarProducto({
    required DatosProducto datos,
    required List<DatosPresentacion> presentaciones,
    Producto? original,
    int disponibilidadInicial = 0,
    CambioImagen foto = const MantenerImagen(),
  }) async {
    final distribuidorId = _distribuidorId;
    final anterior = original?.imagenUrl;
    final String? url;
    switch (foto) {
      case MantenerImagen():
        url = anterior;
      case QuitarImagen():
        url = null;
      case NuevaImagen(:final bytes):
        final tipo = tipoDeImagen(bytes);
        if (tipo == null || validarImagen(bytes) != null) {
          throw const ErrorCatalogo(MotivoErrorCatalogo.datoInvalido);
        }
        url = await _repositorio.subirFoto(distribuidorId, bytes, tipo);
    }

    try {
      await dominio.guardarProducto(
        _repositorio,
        distribuidorId: distribuidorId,
        datos: datos.conImagen(url),
        presentaciones: presentaciones,
        original: original,
        disponibilidadInicial: disponibilidadInicial,
      );
    } finally {
      // También si falló a mitad: parte pudo haberse guardado.
      _ref.invalidate(productosProvider);
    }

    if (anterior != null && anterior != url) {
      final ruta = rutaEnCatalogo(anterior, carpetaFotos(distribuidorId));
      if (ruta != null) {
        try {
          await _repositorio.borrarArchivo(ruta);
        } catch (e, st) {
          // Solo queda un archivo huérfano: no se molesta a la persona.
          developer.log(
            'No se pudo borrar la foto anterior.',
            name: 'catalogo',
            error: e,
            stackTrace: st,
          );
        }
      }
    }
  }

  /// Importa el [plan]: crea las categorías nuevas y luego cada producto,
  /// uno por uno. Si uno falla, sigue con los demás y lo informa.
  /// [alAvanzar] recibe (hechos, total) después de cada producto.
  Future<ResultadoImportacion> importar(
    PlanImportacion plan, {
    void Function(int hechos, int total)? alAvanzar,
  }) async {
    final distribuidorId = _distribuidorId;
    final aGuardar = plan.aGuardar;
    var creados = 0;
    var actualizados = 0;
    final fallidos = <(String, String)>[];
    try {
      // Categorías: las existentes y las que hay que crear, por nombre.
      final existentes = await _repositorio.listarCategorias(distribuidorId);
      final idCategoria = {
        for (final c in existentes) normalizarBusqueda(c.nombre): c.id,
      };
      var orden = existentes.fold<int>(-1, (m, c) => c.orden > m ? c.orden : m);
      for (final nombre in plan.categoriasNuevas) {
        final nueva = await _repositorio.crearCategoria(
          distribuidorId,
          nombre,
          orden: ++orden,
        );
        idCategoria[normalizarBusqueda(nombre)] = nueva.id;
      }

      for (final (i, producto) in aGuardar.indexed) {
        try {
          await _importarProducto(
            distribuidorId,
            producto,
            idCategoria[normalizarBusqueda(producto.categoria ?? '')],
          );
          if (producto.accion == AccionImportacion.nuevo) {
            creados++;
          } else {
            actualizados++;
          }
        } catch (e) {
          fallidos.add((producto.nombre, mensajeDe(e)));
        }
        alAvanzar?.call(i + 1, aGuardar.length);
      }
    } finally {
      _ref
        ..invalidate(productosProvider)
        ..invalidate(categoriasProvider);
    }
    return ResultadoImportacion(
      creados: creados,
      actualizados: actualizados,
      fallidos: fallidos,
    );
  }

  Future<void> _importarProducto(
    String distribuidorId,
    ProductoAImportar producto,
    String? categoriaId,
  ) async {
    final existente = producto.existente;
    if (existente == null) {
      final id = await _repositorio.crearProducto(
        distribuidorId,
        DatosProducto(
          nombre: producto.nombre,
          unidadBase: producto.unidad,
          categoriaId: categoriaId,
          marca: producto.marca,
          sku: producto.sku,
        ),
      );
      for (final (orden, p) in producto.presentaciones.indexed) {
        await _repositorio.crearPresentacion(
          distribuidorId: distribuidorId,
          productoId: id,
          datos: DatosPresentacion(
            nombre: p.nombre,
            factor: p.factor,
            precioBaseCentimos: p.precioCentimos,
          ),
          orden: orden,
        );
      }
      if (producto.disponible > 0) {
        await _repositorio.registrarMovimiento(
          productoId: id,
          tipo: TipoMovimientoStock.ingreso,
          cantidad: producto.disponible,
          nota: 'Importado desde Excel',
        );
      }
      return;
    }

    // Ya existe: precios de las presentaciones que coinciden y las nuevas
    // al final. No se toca su disponibilidad ni sus otros datos.
    var orden = existente.presentaciones.fold<int>(
      -1,
      (m, p) => p.orden > m ? p.orden : m,
    );
    for (final p in producto.presentaciones) {
      final anterior = p.existente;
      if (anterior == null) {
        await _repositorio.crearPresentacion(
          distribuidorId: distribuidorId,
          productoId: existente.id,
          datos: DatosPresentacion(
            nombre: p.nombre,
            factor: p.factor,
            precioBaseCentimos: p.precioCentimos,
          ),
          orden: ++orden,
        );
      } else if (p.cambia) {
        await _repositorio.actualizarPresentacion(
          DatosPresentacion(
            id: anterior.id,
            nombre: anterior.nombre,
            factor: anterior.factor,
            precioBaseCentimos: p.precioCentimos,
            activo: anterior.activo,
          ),
          anterior.orden,
        );
      }
    }
  }

  Future<void> cambiarVisible(
    Producto producto, {
    required bool visible,
  }) async {
    await _repositorio.cambiarActivoProducto(producto.id, activo: visible);
    _ref.invalidate(productosProvider);
  }

  Future<void> registrarMovimiento({
    required String productoId,
    required TipoMovimientoStock tipo,
    required int cantidad,
    String? nota,
  }) async {
    await _repositorio.registrarMovimiento(
      productoId: productoId,
      tipo: tipo,
      cantidad: cantidad,
      nota: nota,
    );
    _ref.invalidate(productosProvider);
  }
}

/// Mensaje para la persona según por qué falló la operación.
String mensajeDe(Object error) {
  final motivo = error is ErrorCatalogo
      ? error.motivo
      : MotivoErrorCatalogo.desconocido;
  return switch (motivo) {
    MotivoErrorCatalogo.skuRepetido =>
      'Ya tienes otro producto con ese SKU. Usa uno distinto.',
    MotivoErrorCatalogo.stockBajoReservado =>
      'No puedes dejar menos de lo que ya está reservado en pedidos.',
    MotivoErrorCatalogo.sinPermiso =>
      'Tu cuenta no puede hacer este cambio. Pídeselo al administrador.',
    MotivoErrorCatalogo.datoInvalido =>
      'Hay un dato que no es válido. Revísalo e inténtalo de nuevo.',
    MotivoErrorCatalogo.desconocido =>
      'No pudimos guardar. Revisa tu conexión e inténtalo de nuevo.',
  };
}
