import 'package:core/core.dart';

import 'catalogo_repositorio.dart';

/// Guarda un producto con sus presentaciones.
///
/// - Sin [original]: crea el producto, sus presentaciones y, si
///   [disponibilidadInicial] es mayor a 0, registra el ingreso.
/// - Con [original]: actualiza el producto, crea las presentaciones nuevas y
///   actualiza solo las que cambiaron. Las presentaciones no se borran (los
///   pedidos las referencian): se desactivan.
///
/// No es una sola transacción: si falla a mitad, lo ya guardado queda y la
/// persona puede reintentar desde el formulario de edición.
Future<void> guardarProducto(
  CatalogoRepositorio repositorio, {
  required String distribuidorId,
  required DatosProducto datos,
  required List<DatosPresentacion> presentaciones,
  Producto? original,
  int disponibilidadInicial = 0,
}) async {
  final String productoId;
  if (original == null) {
    productoId = await repositorio.crearProducto(distribuidorId, datos);
  } else {
    productoId = original.id;
    await repositorio.actualizarProducto(productoId, datos);
  }

  final anteriores = {
    for (final p in original?.presentaciones ?? const <Presentacion>[]) p.id: p,
  };
  for (final (orden, presentacion) in presentaciones.indexed) {
    final anterior = anteriores[presentacion.id];
    final String presentacionId;
    if (anterior == null) {
      presentacionId = await repositorio.crearPresentacion(
        distribuidorId: distribuidorId,
        productoId: productoId,
        datos: presentacion,
        orden: orden,
      );
    } else {
      presentacionId = anterior.id;
      if (_cambio(anterior, presentacion, orden)) {
        await repositorio.actualizarPresentacion(presentacion, orden);
      }
    }
    if (presentacion.tramos case final tramos?) {
      await sincronizarTramos(
        repositorio,
        distribuidorId: distribuidorId,
        presentacionId: presentacionId,
        anteriores: anterior?.preciosVolumen ?? const [],
        nuevos: tramos,
      );
    }
  }

  if (original == null && disponibilidadInicial > 0) {
    await repositorio.registrarMovimiento(
      productoId: productoId,
      tipo: TipoMovimientoStock.ingreso,
      cantidad: disponibilidadInicial,
      nota: 'Disponibilidad inicial',
    );
  }
}

bool _cambio(Presentacion anterior, DatosPresentacion nueva, int orden) =>
    anterior.nombre != nueva.nombre ||
    anterior.factor != nueva.factor ||
    anterior.precioBaseCentimos != nueva.precioBaseCentimos ||
    anterior.activo != nueva.activo ||
    anterior.orden != orden;

/// Deja los precios por cantidad de una presentación como [nuevos].
///
/// La BD no admite dos tramos con la misma cantidad en una presentación,
/// así que el orden importa: primero se borran los que se quitaron o
/// cambiaron de cantidad, luego se actualizan los precios y al final se
/// crean los nuevos (y los que cambiaron de cantidad, otra vez).
Future<void> sincronizarTramos(
  CatalogoRepositorio repositorio, {
  required String distribuidorId,
  required String presentacionId,
  required List<PrecioVolumen> anteriores,
  required List<DatosTramo> nuevos,
}) async {
  final porId = {for (final t in nuevos) ?t.id: t};
  final aCrear = [
    for (final t in nuevos)
      if (t.id == null) t,
  ];
  final aActualizar = <(String, DatosTramo)>[];

  for (final anterior in anteriores) {
    final nuevo = porId[anterior.id];
    if (nuevo == null) {
      await repositorio.borrarPrecioVolumen(anterior.id);
    } else if (nuevo.cantidadMinima != anterior.cantidadMinima) {
      await repositorio.borrarPrecioVolumen(anterior.id);
      aCrear.add(nuevo);
    } else if (nuevo.precioCentimos != anterior.precioCentimos) {
      aActualizar.add((anterior.id, nuevo));
    }
  }
  for (final (id, tramo) in aActualizar) {
    await repositorio.actualizarPrecioVolumen(
      id,
      cantidadMinima: tramo.cantidadMinima,
      precioCentimos: tramo.precioCentimos,
    );
  }
  for (final tramo in aCrear) {
    await repositorio.crearPrecioVolumen(
      distribuidorId: distribuidorId,
      presentacionId: presentacionId,
      cantidadMinima: tramo.cantidadMinima,
      precioCentimos: tramo.precioCentimos,
    );
  }
}
