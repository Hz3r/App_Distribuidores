import 'package:core/core.dart' show supabase;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../tema_app.dart';

part 'avatar_persona.g.dart';

/// Bucket de las fotos de perfil (`docs/contrato.md`, migración 10).
const bucketAvatares = 'avatares';

/// URL pública de la foto guardada en la ruta dada del bucket `avatares`;
/// `null` si no se puede mostrar. Las pruebas lo reemplazan para no pedir
/// nada a la red.
@Riverpod(keepAlive: true)
String? Function(String ruta) urlAvatar(Ref ref) =>
    (ruta) => supabase.storage.from(bucketAvatares).getPublicUrl(ruta);

/// Círculo con la foto de una persona o, si no tiene (o no carga), sus
/// [iniciales].
class AvatarPersona extends ConsumerWidget {
  const AvatarPersona({
    required this.iniciales,
    required this.avatarRuta,
    this.radio = 28,
    super.key,
  });

  final String iniciales;

  /// Ruta de la foto en el bucket `avatares`; `null` si no tiene.
  final String? avatarRuta;
  final double radio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ruta = avatarRuta;
    final url = ruta == null ? null : ref.watch(urlAvatarProvider)(ruta);
    final sinFoto = CircleAvatar(
      radius: radio,
      backgroundColor: context.marca.suave,
      child: Text(
        iniciales,
        style: TextStyle(
          fontSize: radio * 0.64,
          fontWeight: FontWeight.w800,
          color: context.marca.texto,
        ),
      ),
    );
    if (url == null || url.isEmpty) return sinFoto;
    return ClipOval(
      child: Image.network(
        url,
        width: radio * 2,
        height: radio * 2,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => sinFoto,
        // Mientras carga, las iniciales.
        frameBuilder: (_, imagen, cuadro, sincronica) =>
            sincronica || cuadro != null ? imagen : sinFoto,
      ),
    );
  }
}
