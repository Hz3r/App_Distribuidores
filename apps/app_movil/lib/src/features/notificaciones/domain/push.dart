import '../../../config/rutas.dart';

/// Un aviso push que la persona tocó. Cada toque es una instancia distinta
/// (sin `==` por valor): tocar dos veces el aviso del mismo pedido son dos
/// aperturas.
class AperturaPush {
  const AperturaPush({this.pedidoId, this.distribuidorId});

  /// El pedido del que habla el aviso, si habla de uno.
  final String? pedidoId;

  /// El distribuidor al que pertenece la notificación.
  final String? distribuidorId;

  @override
  String toString() => 'AperturaPush($pedidoId, $distribuidorId)';
}

/// Lee la apertura de los datos que la Edge Function `enviar-push` pone en el
/// mensaje (`pedido_id`, `distribuidor_id`). Lo que no sea un texto no vacío
/// se ignora.
AperturaPush aperturaDe(Map<String, dynamic> datos) {
  String? texto(String clave) {
    final valor = datos[clave];
    return valor is String && valor.trim().isNotEmpty ? valor.trim() : null;
  }

  return AperturaPush(
    pedidoId: texto('pedido_id'),
    distribuidorId: texto('distribuidor_id'),
  );
}

/// A dónde lleva tocar un aviso: al pedido, si es del distribuidor con el que
/// se está dentro ([distribuidorActivo]); si no, a "Notificaciones" (el
/// pedido de otro distribuidor no se puede abrir sin cambiar de
/// distribuidor).
String rutaDeApertura(AperturaPush apertura, {String? distribuidorActivo}) {
  final pedidoId = apertura.pedidoId;
  final deOtro =
      apertura.distribuidorId != null &&
      apertura.distribuidorId != distribuidorActivo;
  if (pedidoId == null || deOtro) return AppRutas.notificaciones;
  return AppRutas.detallePedido(pedidoId);
}

/// El servicio de notificaciones push del teléfono (Firebase Cloud
/// Messaging). Las pruebas lo reemplazan con un doble.
abstract interface class PushServicio {
  /// `android` o `ios`: lo que espera `registrar_dispositivo`.
  String get plataforma;

  /// Prepara el servicio y pide permiso para mostrar notificaciones.
  /// Devuelve `false` si este teléfono no tendrá push: no está configurado,
  /// la plataforma no lo admite o la persona no dio permiso.
  Future<bool> iniciar();

  /// El token de este dispositivo; `null` si todavía no hay.
  Future<String?> token();

  /// Emite cuando Firebase cambia el token del dispositivo.
  Stream<String> get tokensNuevos;

  /// Los avisos que la persona toca, incluido el que abrió la app si estaba
  /// cerrada.
  Stream<AperturaPush> get aperturas;

  /// Emite cuando llega un aviso con la app abierta (el sistema no lo
  /// muestra: la campana se actualiza).
  Stream<void> get enPrimerPlano;

  /// Invalida el token del dispositivo: deja de recibir avisos hasta que se
  /// pida otro.
  Future<void> olvidarToken();
}

/// Guarda y quita el dispositivo de la persona con sesión en
/// `dispositivos_push`.
abstract interface class DispositivosRepositorio {
  /// `registrar_dispositivo`: deja [token] a nombre de la persona; si era de
  /// otra cuenta en el mismo teléfono, lo reasigna.
  Future<void> registrar({required String token, required String plataforma});

  /// `quitar_dispositivo`: borra [token] si es de la persona. No falla si no
  /// existe.
  Future<void> quitar(String token);
}
