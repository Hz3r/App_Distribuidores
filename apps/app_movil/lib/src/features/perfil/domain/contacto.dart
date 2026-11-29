/// Iniciales para el círculo del perfil: las de las dos primeras palabras
/// ("Bodega Don Pepe" → "BD"); con una sola palabra, sus dos primeras
/// letras; sin texto, "?".
String iniciales(String nombre) {
  final palabras = nombre
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (palabras.isEmpty) return '?';
  if (palabras.length == 1) {
    final unica = palabras.single;
    return (unica.length < 2 ? unica : unica.substring(0, 2)).toUpperCase();
  }
  return '${palabras[0][0]}${palabras[1][0]}'.toUpperCase();
}

/// Enlace `tel:` del [telefono], o `null` si tiene menos de 6 dígitos. Un
/// celular peruano (9 dígitos que empiezan en 9, o 11 que empiezan en 51)
/// lleva `+51`; un número que ya empezaba con `+` conserva el `+`.
Uri? enlaceLlamada(String? telefono) {
  if (telefono == null) return null;
  final digitos = _soloDigitos(telefono);
  if (digitos.length < 6) return null;
  final peruano = _conCodigoPeru(digitos);
  if (peruano != null) return Uri(scheme: 'tel', path: '+$peruano');
  final conMas = telefono.trim().startsWith('+') ? '+' : '';
  return Uri(scheme: 'tel', path: '$conMas$digitos');
}

/// Enlace de WhatsApp (`https://wa.me/51987654321`) del [telefono], o `null`
/// si no es un celular peruano.
Uri? enlaceWhatsapp(String? telefono) {
  if (telefono == null) return null;
  final peruano = _conCodigoPeru(_soloDigitos(telefono));
  return peruano == null ? null : Uri.https('wa.me', '/$peruano');
}

String _soloDigitos(String texto) => texto.replaceAll(RegExp(r'\D'), '');

/// Los [digitos] de un celular peruano con el código de país (`51`), o
/// `null` si no lo es.
String? _conCodigoPeru(String digitos) {
  if (digitos.length == 9 && digitos.startsWith('9')) return '51$digitos';
  if (digitos.length == 11 && digitos.startsWith('51')) return digitos;
  return null;
}
