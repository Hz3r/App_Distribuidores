import 'package:material_ui/material_ui.dart';

import '../tema_app.dart';

/// El logo del distribuidor en un círculo. Sin [url], mientras carga o si no
/// carga, un icono de tienda sobre el color de su marca.
class LogoDistribuidor extends StatelessWidget {
  const LogoDistribuidor({required this.url, this.radio = 24, super.key});

  /// `config_tema.logo_url`; `null` o vacío si no tiene logo.
  final String? url;
  final double radio;

  @override
  Widget build(BuildContext context) {
    final marca = context.marca;
    final sinLogo = CircleAvatar(
      radius: radio,
      backgroundColor: marca.primario,
      child: Icon(Icons.storefront, color: marca.sobrePrimario),
    );
    final url = this.url?.trim() ?? '';
    if (url.isEmpty) return sinLogo;
    return ClipOval(
      child: Container(
        width: radio * 2,
        height: radio * 2,
        // Un logo con transparencia se ve sobre blanco, no sobre el fondo.
        color: Colors.white,
        child: Image.network(
          url,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => sinLogo,
          frameBuilder: (_, imagen, cuadro, sincronica) =>
              sincronica || cuadro != null ? imagen : sinLogo,
        ),
      ),
    );
  }
}
