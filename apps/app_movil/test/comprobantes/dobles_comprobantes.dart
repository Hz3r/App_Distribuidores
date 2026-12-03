import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:app_movil/src/features/comprobantes/domain/avisos_pago_repositorio.dart';
import 'package:app_movil/src/shared/elegir_imagen.dart';
import 'package:core/core.dart';

/// Un PNG válido de 1×1, para que la vista previa se pueda dibujar.
final Uint8List pngDePrueba = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
  '60e6kgAAAABJRU5ErkJggg==',
);

/// Imagen de prueba, en PNG, como la entrega el selector de la app.
ImagenElegida imagenDePrueba() =>
    (bytes: pngDePrueba, extension: 'png', tipoMime: 'image/png');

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

/// Lo que recibió `enviar` en una llamada.
typedef LlamadaEnviarComprobante = ({
  String pedidoId,
  int montoCentimos,
  MetodoPago metodo,
  String imagenRuta,
  String? numeroOperacion,
});

/// Doble de [AvisosPagoRepositorio]. `dePedido` devuelve [enviados] o lanza
/// [errorLeer]. `enviar` lanza [errorEnviar] si no es null; si
/// [respuestaEnviar] no es null, espera a que la prueba lo complete; si todo
/// va bien, suma el comprobante a [enviados]. Anota cada llamada.
///
/// La subida de la foto tiene su propio doble: `ComprobantesRepositorioFijo`
/// (`test/soporte/dobles_cliente.dart`).
class AvisosPagoRepositorioFijo implements AvisosPagoRepositorio {
  AvisosPagoRepositorioFijo({List<ComprobantePago>? enviados})
    : enviados = enviados ?? [];

  List<ComprobantePago> enviados;
  Object? errorLeer;
  Object? errorEnviar;
  Completer<void>? respuestaEnviar;

  final lecturas = <String>[];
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
