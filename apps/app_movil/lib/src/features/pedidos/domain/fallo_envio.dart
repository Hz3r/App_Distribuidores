import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

/// Por qué falló el envío de un pedido.
enum TipoFallo {
  /// Stock insuficiente (`P0001`).
  stock,

  /// Un producto ya no está disponible (`P0002`).
  noDisponible,

  /// El distribuidor no recibe pedidos (`P0003`).
  distribuidorCerrado,

  /// No se pudo usar crédito (`P0004`).
  credito,

  /// A crédito con un producto que solo se vende al contado (`P0004` cuyo
  /// mensaje nombra el producto).
  soloContado,

  /// La cuenta perdió el acceso (`42501`).
  sinAcceso,

  /// Falta el comprobante de pago, no es válido o ya se usó (`P0007`).
  comprobante,

  /// La dirección de entrega elegida ya no existe (`P0008`).
  direccion,

  /// La base lo rechazó por otro motivo: el pedido no se creó.
  rechazado,

  /// Sin respuesta de la base (red, tiempo agotado, error desconocido): el
  /// pedido pudo haberse creado.
  ambiguo,
}

/// Mensaje cuando no se sabe si el pedido llegó y se comprobó que no.
const mensajeSinConexion =
    'No se pudo enviar el pedido. Revisa tu conexión e inténtalo de nuevo.';

/// Clasifica el [error] de `crear_pedido` y da el mensaje para la persona.
({TipoFallo tipo, String mensaje}) clasificarFallo(Object error) {
  if (error is PostgrestException) {
    switch (error.code) {
      case 'P0001':
        return (
          tipo: TipoFallo.stock,
          mensaje: '${error.message} Ajusta la cantidad.',
        );
      case 'P0002':
        return (
          tipo: TipoFallo.noDisponible,
          mensaje: 'Un producto de tu carrito ya no está disponible.',
        );
      case 'P0003':
        return (
          tipo: TipoFallo.distribuidorCerrado,
          mensaje: 'Tu distribuidor no está recibiendo pedidos por ahora.',
        );
      case 'P0004' when error.message.endsWith(_sufijoSoloContado):
        return (
          tipo: TipoFallo.soloContado,
          mensaje: '${error.message}. Elige Contado o quítalo del carrito.',
        );
      case 'P0004':
        return (
          tipo: TipoFallo.credito,
          mensaje:
              'No se pudo usar crédito: revisa tu límite o tus pagos vencidos.',
        );
      case 'P0007':
        return (
          tipo: TipoFallo.comprobante,
          mensaje:
              'No pudimos usar tu comprobante de pago. Adjúntalo de nuevo.',
        );
      case 'P0008':
        return (
          tipo: TipoFallo.direccion,
          mensaje: 'La dirección de entrega ya no existe. Elige otra.',
        );
      case '42501':
        return (
          tipo: TipoFallo.sinAcceso,
          mensaje: 'Tu cuenta ya no tiene acceso a este distribuidor.',
        );
      case final codigo? when _sqlstate.hasMatch(codigo):
        return (
          tipo: TipoFallo.rechazado,
          mensaje: 'No se pudo enviar el pedido.',
        );
    }
  }
  return (tipo: TipoFallo.ambiguo, mensaje: mensajeSinConexion);
}

/// Final del mensaje de `crear_pedido` cuando un producto del pedido a
/// crédito tiene `acepta_credito = false` (contrato, migración 9).
const _sufijoSoloContado = 'solo se vende al contado';

/// Código SQLSTATE: 5 caracteres. Los de PostgREST (`PGRST…`) y los HTTP no
/// lo son: no prueban que la base haya respondido.
final _sqlstate = RegExp(r'^[0-9A-Z]{5}$');
