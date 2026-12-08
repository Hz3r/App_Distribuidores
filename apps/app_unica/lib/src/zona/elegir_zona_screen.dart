import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'zona_providers.dart';

/// Pregunta a dónde entrar a quien administra un distribuidor y además
/// compra (o reparte) con la misma cuenta.
class ElegirZonaScreen extends ConsumerWidget {
  const ElegirZonaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final elegida = ref.read(zonaElegidaProvider.notifier);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '¿A dónde quieres entrar?',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Tu cuenta administra un distribuidor y también hace '
                    'pedidos. Para cambiar, cierra sesión y vuelve a entrar.',
                  ),
                  const SizedBox(height: 24),
                  _Opcion(
                    icono: Icons.storefront_outlined,
                    titulo: 'Panel del distribuidor',
                    detalle: 'Productos, pedidos, clientes y cobros.',
                    alTocar: elegida.administrar,
                  ),
                  const SizedBox(height: 12),
                  _Opcion(
                    icono: Icons.shopping_cart_outlined,
                    titulo: 'Hacer pedidos',
                    detalle: 'Catálogo, carrito y tus compras.',
                    alTocar: elegida.comprar,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Opcion extends StatelessWidget {
  const _Opcion({
    required this.icono,
    required this.titulo,
    required this.detalle,
    required this.alTocar,
  });

  final IconData icono;
  final String titulo;
  final String detalle;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    return Card.outlined(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Icon(icono),
        title: Text(titulo),
        subtitle: Text(detalle),
        trailing: const Icon(Icons.chevron_right),
        onTap: alTocar,
      ),
    );
  }
}
