import 'dart:developer' as developer;
import 'dart:typed_data';

import 'package:core/core.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../shared/imagenes.dart';
import '../../sesion/presentation/control_acceso.dart';
import '../data/catalogo_repositorio_supabase.dart';
import '../domain/catalogo_repositorio.dart';
import '../domain/guardar_producto.dart' as dominio;

part 'catalogo_providers.g.dart';

/// Repositorio inyectable; las pruebas lo reemplazan con un doble. Único
/// lugar de `presentation` que construye la implementación de `data`.
@Riverpod(keepAlive: true)
CatalogoRepositorio catalogoRepositorio(Ref ref) =>
    CatalogoRepositorioSupabase(supabase);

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

  /// Aplica los cambios de nombre, orden, visibilidad y foto, y crea las
  /// [nuevas], una por una. Cada foto nueva se sube justo antes de guardar
  /// su categoría. Si falla a mitad, lo ya guardado queda; igual se vuelve
  /// a leer la lista.
  Future<void> guardarCategorias(
    List<CambioCategoria> cambios, {
    List<NuevaCategoria> nuevas = const [],
  }) async {
    final distribuidorId = _distribuidorId;
    final fotoAnterior = {
      for (final c
          in _ref.read(categoriasProvider).value ?? const <Categoria>[])
        c.id: c.imagenUrl,
    };
    // Fotos que dejaron de usarse: se borran al final.
    final sinUso = <String>[];
    try {
      for (final cambio in cambios) {
        if (cambio.vacio) continue;
        final url = switch (cambio.foto) {
          NuevaImagen(:final bytes) => await _subirFotoCategoria(
            distribuidorId,
            bytes,
          ),
          MantenerImagen() || QuitarImagen() => null,
        };
        await _repositorio.actualizarCategoria(cambio, imagenUrl: url);
        if (cambio.foto is! MantenerImagen) {
          if (fotoAnterior[cambio.id] case final anterior?) {
            sinUso.add(anterior);
          }
        }
      }
      for (final nueva in nuevas) {
        final url = switch (nueva.foto) {
          final bytes? => await _subirFotoCategoria(distribuidorId, bytes),
          null => null,
        };
        await _repositorio.crearCategoria(
          distribuidorId,
          nueva.nombre.trim(),
          orden: nueva.orden,
          imagenUrl: url,
        );
      }
    } finally {
      _ref
        ..invalidate(categoriasProvider)
        // Ocultar una categoría cambia lo que ven los clientes.
        ..invalidate(productosProvider);
      for (final anterior in sinUso) {
        await _borrarSiEsDelPanel(anterior, carpetaCategorias(distribuidorId));
      }
    }
  }

  Future<String> _subirFotoCategoria(String distribuidorId, Uint8List bytes) {
    final tipo = tipoDeImagen(bytes);
    if (tipo == null || validarImagen(bytes) != null) {
      throw const ErrorCatalogo(MotivoErrorCatalogo.datoInvalido);
    }
    return _repositorio.subirFoto(
      distribuidorId,
      bytes,
      tipo,
      carpeta: carpetaCategorias(distribuidorId),
    );
  }

  /// Borra del bucket la imagen de [url] si está en [carpeta] (la subió el
  /// panel). Si no se puede, solo queda un archivo huérfano: no se molesta
  /// a la persona.
  Future<void> _borrarSiEsDelPanel(String url, String carpeta) async {
    final ruta = rutaEnCatalogo(url, carpeta);
    if (ruta == null) return;
    try {
      await _repositorio.borrarArchivo(ruta);
    } catch (e, st) {
      developer.log(
        'No se pudo borrar la foto anterior.',
        name: 'catalogo',
        error: e,
        stackTrace: st,
      );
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
      await _borrarSiEsDelPanel(anterior, carpetaFotos(distribuidorId));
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
