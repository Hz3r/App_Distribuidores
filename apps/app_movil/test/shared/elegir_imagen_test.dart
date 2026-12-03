import 'package:app_movil/src/features/carrito/data/comprobantes_repositorio_supabase.dart';
import 'package:app_movil/src/features/perfil/data/perfil_repositorio_supabase.dart';
import 'package:app_movil/src/shared/elegir_imagen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('png y webp se conservan; lo demás se sube como jpg', () {
    expect(formatoDeImagen('captura.PNG'), (
      extension: 'png',
      tipoMime: 'image/png',
    ));
    expect(formatoDeImagen('foto.webp'), (
      extension: 'webp',
      tipoMime: 'image/webp',
    ));
    for (final nombre in [
      'foto.jpg',
      'IMG_01.JPEG',
      'foto.heic',
      'sin_punto',
    ]) {
      expect(formatoDeImagen(nombre), (
        extension: 'jpg',
        tipoMime: 'image/jpeg',
      ), reason: nombre);
    }
  });

  test('el comprobante va a la carpeta de la bodega', () {
    expect(
      rutaComprobante(
        distribuidorId: 'd1',
        clienteId: 'b1',
        nombre: 'abc',
        extension: 'jpg',
      ),
      'd1/b1/abc.jpg',
    );
  });

  test('la foto de perfil va a la carpeta de la persona, con un nombre que '
      'la base acepta', () {
    final ruta = rutaAvatar(
      perfilId: 'u1',
      marca: 1764770400000,
      extension: 'png',
    );
    expect(ruta, 'u1/foto-1764770400000.png');
    // El mismo patrón del check de perfiles.avatar_ruta.
    expect(RegExp(r'^u1/[A-Za-z0-9._-]{1,80}$').hasMatch(ruta), isTrue);
  });
}
