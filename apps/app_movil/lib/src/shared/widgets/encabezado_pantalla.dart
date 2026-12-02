import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Encabezado de una pantalla secundaria: "volver" y el [titulo]. Atrás
/// vuelve a la pantalla anterior o, si se llegó directo, a [rutaSiNoHayAtras].
/// [accion] va a la derecha.
class EncabezadoPantalla extends StatelessWidget {
  const EncabezadoPantalla({
    required this.titulo,
    required this.rutaSiNoHayAtras,
    this.accion,
    super.key,
  });

  final String titulo;
  final String rutaSiNoHayAtras;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 8, 4),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Volver',
            onPressed: () {
              final router = GoRouter.of(context);
              if (router.canPop()) {
                router.pop();
              } else {
                router.go(rutaSiNoHayAtras);
              }
            },
            icon: const Icon(Icons.arrow_back),
          ),
          Expanded(
            child: Text(
              titulo,
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(fontSize: 22),
            ),
          ),
          ?accion,
        ],
      ),
    );
  }
}
