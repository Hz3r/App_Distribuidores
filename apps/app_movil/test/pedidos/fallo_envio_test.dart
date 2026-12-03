import 'dart:async';

import 'package:app_movil/src/features/pedidos/domain/fallo_envio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

PostgrestException error(String? codigo, [String mensaje = 'mensaje']) =>
    PostgrestException(message: mensaje, code: codigo);

void main() {
  test('P0001: stock, con el mensaje de la base y "Ajusta la cantidad."', () {
    final fallo = clasificarFallo(
      error('P0001', 'Stock insuficiente de Cerveza Rubia: quedan 3.'),
    );
    expect(fallo.tipo, TipoFallo.stock);
    expect(
      fallo.mensaje,
      'Stock insuficiente de Cerveza Rubia: quedan 3. Ajusta la cantidad.',
    );
  });

  test('P0002: un producto ya no está disponible', () {
    final fallo = clasificarFallo(error('P0002'));
    expect(fallo.tipo, TipoFallo.noDisponible);
    expect(fallo.mensaje, 'Un producto de tu carrito ya no está disponible.');
  });

  test('P0003: el distribuidor no recibe pedidos', () {
    final fallo = clasificarFallo(error('P0003'));
    expect(fallo.tipo, TipoFallo.distribuidorCerrado);
    expect(
      fallo.mensaje,
      'Tu distribuidor no está recibiendo pedidos por ahora.',
    );
  });

  test('P0004: crédito', () {
    final fallo = clasificarFallo(error('P0004'));
    expect(fallo.tipo, TipoFallo.credito);
    expect(
      fallo.mensaje,
      'No se pudo usar crédito: revisa tu límite o tus pagos vencidos.',
    );
  });

  test('P0004 por un producto solo contado: lo nombra y dice qué hacer', () {
    final fallo = clasificarFallo(
      error('P0004', 'Cigarros solo se vende al contado'),
    );
    expect(fallo.tipo, TipoFallo.soloContado);
    expect(
      fallo.mensaje,
      'Cigarros solo se vende al contado. Elige Contado o quítalo del '
      'carrito.',
    );
  });

  test('42501: sin acceso', () {
    final fallo = clasificarFallo(error('42501'));
    expect(fallo.tipo, TipoFallo.sinAcceso);
    expect(fallo.mensaje, 'Tu cuenta ya no tiene acceso a este distribuidor.');
  });

  test('otro SQLSTATE de 5 caracteres: rechazado', () {
    for (final codigo in ['22023', '23505', 'P0006', '42883']) {
      final fallo = clasificarFallo(error(codigo));
      expect(fallo.tipo, TipoFallo.rechazado, reason: codigo);
      expect(fallo.mensaje, 'No se pudo enviar el pedido.');
    }
  });

  test('sin código o con un código que no es SQLSTATE: ambiguo', () {
    for (final codigo in [null, '', 'PGRST301', '500']) {
      expect(
        clasificarFallo(error(codigo)).tipo,
        TipoFallo.ambiguo,
        reason: '$codigo',
      );
    }
  });

  test('otras excepciones y tiempo agotado: ambiguo', () {
    expect(clasificarFallo(Exception('socket')).tipo, TipoFallo.ambiguo);
    expect(clasificarFallo(TimeoutException('lento')).tipo, TipoFallo.ambiguo);
    expect(clasificarFallo(StateError('raro')).tipo, TipoFallo.ambiguo);
  });

  test('el mensaje del ambiguo habla de la conexión', () {
    expect(
      clasificarFallo(Exception('socket')).mensaje,
      'No se pudo enviar el pedido. Revisa tu conexión e inténtalo de nuevo.',
    );
  });

  test('P0007: el comprobante no sirvió', () {
    final fallo = clasificarFallo(error('P0007', 'Falta el comprobante'));
    expect(fallo.tipo, TipoFallo.comprobante);
    expect(
      fallo.mensaje,
      'No pudimos usar tu comprobante de pago. Adjúntalo de nuevo.',
    );
  });

  test('P0008: la dirección elegida ya no existe', () {
    final fallo = clasificarFallo(error('P0008'));
    expect(fallo.tipo, TipoFallo.direccion);
    expect(fallo.mensaje, 'La dirección de entrega ya no existe. Elige otra.');
  });
}
