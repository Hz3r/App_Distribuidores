import 'package:material_ui/material_ui.dart';

/// Ancho, en puntos, por debajo del cual un formulario se considera angosto
/// (un celular en vertical): sus campos dejan de ir lado a lado.
const anchoFormularioAngosto = 420.0;

/// Campos de un formulario lado a lado, repartiéndose el ancho por igual.
/// Cuando el espacio es angosto (menos de [anchoFormularioAngosto]) van uno
/// debajo del otro, a todo el ancho: lado a lado sus etiquetas se cortaban.
class CamposEnFila extends StatelessWidget {
  const CamposEnFila({required this.campos, this.separacion = 12, super.key});

  final List<Widget> campos;
  final double separacion;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, limites) {
        if (limites.maxWidth < anchoFormularioAngosto) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, campo) in campos.indexed) ...[
                if (i > 0) SizedBox(height: separacion),
                campo,
              ],
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, campo) in campos.indexed) ...[
              if (i > 0) SizedBox(width: separacion),
              Expanded(child: campo),
            ],
          ],
        );
      },
    );
  }
}
