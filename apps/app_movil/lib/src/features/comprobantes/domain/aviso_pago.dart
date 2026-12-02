import 'package:core/core.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

/// Largo máximo del número de operación (el de la base).
const maxNumeroOperacion = 60;

/// Tamaño máximo de la foto: el del bucket `comprobantes` (5 MB).
const maxBytesFoto = 5 * 1024 * 1024;

/// Por qué una foto de [bytes] bytes no sirve como comprobante, o `null` si
/// sirve. La app ya la achica al elegirla; esto evita subir una que el bucket
/// rechazaría.
String? errorDeFoto(int bytes) {
  if (bytes == 0) return 'No pudimos leer la foto. Elige otra.';
  if (bytes > maxBytesFoto) {
    return 'La foto pesa demasiado. Elige otra o tómala de nuevo.';
  }
  return null;
}

/// Métodos con los que se puede avisar un pago: el efectivo no lleva
/// comprobante (lo cobra el distribuidor).
const metodosConComprobante = [
  MetodoPago.billeteraDigital,
  MetodoPago.transferencia,
];

/// Nombre del método para la bodega.
String nombreMetodo(MetodoPago metodo) => switch (metodo) {
  MetodoPago.efectivo => 'Efectivo',
  MetodoPago.billeteraDigital => 'Yape / Plin',
  MetodoPago.transferencia => 'Transferencia',
};

/// Si la bodega puede avisar un pago de [pedido]: le falta pagar algo, no
/// está cancelado y no tiene ya un comprobante en revisión.
bool puedeAvisarPago(Pedido pedido, List<ComprobantePago> comprobantes) =>
    pedido.estado != EstadoPedido.cancelado &&
    pedido.saldoPendienteCentimos > 0 &&
    !comprobantes.any((c) => c.estado == EstadoComprobante.pendiente);

/// Método que se propone al avisar: el que eligió al pedir, salvo efectivo.
MetodoPago metodoSugerido(Pedido pedido) =>
    pedido.metodoPago == MetodoPago.transferencia
    ? MetodoPago.transferencia
    : MetodoPago.billeteraDigital;

/// Convierte el monto escrito a céntimos, sin pasar por `double`. Acepta
/// `62.90`, `62,90`, `S/ 62.90` y `1234`. `null` si no es un monto.
int? montoEnCentimos(String texto) {
  var limpio = texto.replaceAll(RegExp(r'\s'), '');
  if (limpio.toUpperCase().startsWith('S/')) limpio = limpio.substring(2);
  limpio = limpio.replaceFirst(',', '.');
  final partes = RegExp(r'^(\d{1,7})(?:\.(\d{1,2}))?$').firstMatch(limpio);
  if (partes == null) return null;
  final decimales = (partes.group(2) ?? '').padRight(2, '0');
  return int.parse(partes.group(1)!) * 100 + int.parse(decimales);
}

/// Céntimos como texto para editar, sin símbolo: `6290` → `62.90`.
String montoEditable(int centimos) =>
    '${centimos ~/ 100}.${(centimos % 100).toString().padLeft(2, '0')}';

/// Por qué el monto escrito no vale para un pedido al que le faltan
/// [saldoCentimos]; `null` si vale.
String? errorDeMonto(String texto, {required int saldoCentimos}) {
  final monto = montoEnCentimos(texto);
  if (monto == null || monto <= 0) return 'Escribe cuánto pagaste.';
  if (monto > saldoCentimos) {
    return 'Lo que falta pagar es ${saldoCentimos.formatoSoles}.';
  }
  return null;
}

/// Mensaje cuando el envío falla sin respuesta de la base.
const mensajeEnvioSinConexion =
    'No pudimos enviar el comprobante. Revisa tu conexión e inténtalo de '
    'nuevo.';

/// Mensaje para la persona según por qué `enviar_comprobante_pago` (o la
/// subida de la foto) falló.
String mensajeDeEnvio(Object error) {
  if (error is! PostgrestException) return mensajeEnvioSinConexion;
  return switch (error.code) {
    // Cancelado, ya pagado o con un comprobante en revisión.
    'P0006' =>
      'Este pedido ya no admite un aviso de pago: ya está pagado, fue '
          'cancelado o tiene un comprobante en revisión.',
    '22023' =>
      'Revisa los datos: el monto no puede pasar de lo que falta pagar.',
    '42501' || 'P0002' => 'Tu cuenta no puede avisar pagos de este pedido.',
    _ => mensajeEnvioSinConexion,
  };
}

/// La base dijo que el pedido cambió y ya no admite el aviso: hay que
/// volver a leerlo.
bool esPedidoQueCambio(Object error) =>
    error is PostgrestException && error.code == 'P0006';

/// Texto del estado de un comprobante para la bodega.
String etiquetaEstadoComprobante(EstadoComprobante estado) => switch (estado) {
  EstadoComprobante.pendiente => 'En revisión',
  EstadoComprobante.aprobado => 'Pago confirmado',
  EstadoComprobante.rechazado => 'Rechazado',
};
