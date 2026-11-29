import 'package:app_movil/src/features/perfil/data/perfil_repositorio_supabase.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('los parámetros de completar_datos_negocio llevan los nombres de la '
      'función', () {
    expect(
      parametrosCompletarDatosNegocio(
        distribuidorId: 'd1',
        documento: '20601234567',
        direccion: 'Av. Los Olivos 123',
        referencia: 'Frente al parque',
        telefono: '987654321',
      ),
      {
        'p_distribuidor_id': 'd1',
        'p_documento': '20601234567',
        'p_direccion': 'Av. Los Olivos 123',
        'p_referencia': 'Frente al parque',
        'p_telefono': '987654321',
      },
    );
  });

  test('un dato que no cambió no se envía', () {
    expect(
      parametrosCompletarDatosNegocio(
        distribuidorId: 'd1',
        direccion: 'Jr. Lima 456',
      ),
      {'p_distribuidor_id': 'd1', 'p_direccion': 'Jr. Lima 456'},
    );
  });
}
