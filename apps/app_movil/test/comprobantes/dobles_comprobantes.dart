import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:app_movil/src/features/comprobantes/domain/comprobantes_repositorio.dart';
import 'package:app_movil/src/features/comprobantes/domain/foto_comprobante.dart';
import 'package:core/core.dart';

/// Un PNG válido de 1×1, para que la vista previa se pueda dibujar.
final Uint8List pngDePrueba = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
  '60e6kgAAAABJRU5ErkJggg==',
);

/// Foto de prueba, en PNG.
FotoComprobante fotoDePrueba() =>
    FotoComprobante(bytes: pngDePrueba, extension: 'png');

/// Comprobante de prueba del pedido `ped-1` de la bodega `cn-d1`: por
/// defecto S/ 152.90 por Yape / Plin, en revisión.
ComprobantePago comprobanteDePrueba(
  String id, {
  String pedidoId = 'ped-1',
  int monto = 15290,
  MetodoPago metodo = MetodoPago.billeteraDigital,
  String? operacion,
  EstadoComprobante estado = EstadoComprobante.pendiente,
  String? motivoRechazo,
  DateTime? creadoEn,
}) => ComprobantePago(
  id: id,
  distribuidorId: 'd1',
  pedidoId: pedidoId,
  clienteId: 'cn-d1',
  montoCentimos: monto,
  metodo: metodo,
  numeroOperacion: operacion,
  imagenRuta: 'd1/cn-d1/$id.png',
  estado: estado,
  motivoRechazo: motivoRechazo,
  creadoEn: creadoEn ?? DateTime.utc(2026, 11, 26, 14, 40),
);

/// Lo que recibió `subirFoto` en una llamada.
typedef LlamadaSubirFoto = ({
  String distribuidorId,
  String clienteId,
  String nombre,
  String extension,
});

/// Lo que recibió `enviar` en una llamada.
typedef LlamadaEnviarComprobante = ({
  String pedidoId,
  int montoCentimos,
  MetodoPago metodo,
  String imagenRuta,
  String? numeroOperacion,
});

/// Doble de [ComprobantesRepositorio]. `dePedido` devuelve [enviados] o
/// lanza [errorLeer]. `subirFoto` devuelve la ruta que usaría la base o lanza
/// [errorSubir]. `enviar` lanza [errorEnviar] si no es null; si
/// [respuestaEnviar] no es null, espera a que la prueba lo complete; si todo
/// va bien, suma el comprobante a [enviados]. Anota cada llamada.
class ComprobantesRepositorioFijo implements ComprobantesRepositorio {
  ComprobantesRepositorioFijo({List<ComprobantePago>? enviados})
    : enviados = enviados ?? [];

  List<ComprobantePago> enviados;
  Object? errorLeer;
  Object? errorSubir;
  Object? errorEnviar;
  Completer<void>? respuestaEnviar;

  final lecturas = <String>[];
  final llamadasSubir = <LlamadaSubirFoto>[];
  final llamadasEnviar = <LlamadaEnviarComprobante>[];

  @override
  Future<List<ComprobantePago>> dePedido(String pedidoId) async {
    lecturas.add(pedidoId);
    final fallo = errorLeer;
    if (fallo != null) throw fallo;
    return [
      for (final c in enviados)
        if (c.pedidoId == pedidoId) c,
    ];
  }

  @override
  Future<String> subirFoto({
    required String distribuidorId,
    required String clienteId,
    required String nombre,
    required FotoComprobante foto,
  }) async {
    llamadasSubir.add((
      distribuidorId: distribuidorId,
      clienteId: clienteId,
      nombre: nombre,
      extension: foto.extension,
    ));
    final fallo = errorSubir;
    if (fallo != null) throw fallo;
    return '$distribuidorId/$clienteId/$nombre.${foto.extension}';
  }

  @override
  Future<String> enviar({
    required String pedidoId,
    required int montoCentimos,
    required MetodoPago metodo,
    required String imagenRuta,
    String? numeroOperacion,
  }) async {
    llamadasEnviar.add((
      pedidoId: pedidoId,
      montoCentimos: montoCentimos,
      metodo: metodo,
      imagenRuta: imagenRuta,
      numeroOperacion: numeroOperacion,
    ));
    await respuestaEnviar?.future;
    final fallo = errorEnviar;
    if (fallo != null) throw fallo;
    final id = 'cp-${enviados.length + 1}';
    final operacion = numeroOperacion?.trim() ?? '';
    enviados = [
      comprobanteDePrueba(
        id,
        pedidoId: pedidoId,
        monto: montoCentimos,
        metodo: metodo,
        operacion: operacion.isEmpty ? null : operacion,
      ).copyWith(imagenRuta: imagenRuta),
      ...enviados,
    ];
    return id;
  }
}

/// Doble de [SelectorFoto]: devuelve [foto] (`null` es "no eligió ninguna") o
/// lanza [error]. Anota de dónde se pidió cada foto.
class SelectorFotoFijo implements SelectorFoto {
  SelectorFotoFijo({this.foto});

  FotoComprobante? foto;
  Object? error;
  final origenes = <OrigenFoto>[];

  @override
  Future<FotoComprobante?> elegir(OrigenFoto origen) async {
    origenes.add(origen);
    final fallo = error;
    if (fallo != null) throw fallo;
    return foto;
  }
}
