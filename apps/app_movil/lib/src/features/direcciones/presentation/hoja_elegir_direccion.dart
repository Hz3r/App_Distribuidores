import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/lectura_vigente.dart';
import '../../../shared/tema_app.dart';
import 'direcciones_providers.dart';

/// Lo que la persona decide en [mostrarHojaElegirDireccion].
sealed class EleccionDireccion {
  const EleccionDireccion();
}

/// Entregar en [direccion]; `null` es la dirección del negocio.
class EntregarEn extends EleccionDireccion {
  const EntregarEn(this.direccion);

  final DireccionEntrega? direccion;
}

/// Ir a "Datos del negocio" a poner o corregir la dirección del negocio.
class EditarDireccionNegocio extends EleccionDireccion {
  const EditarDireccionNegocio();
}

/// Ir a "Direcciones de entrega" a agregar, editar o borrar.
class AdministrarDirecciones extends EleccionDireccion {
  const AdministrarDirecciones();
}

/// Hoja del carrito para elegir a dónde va el pedido: la dirección del
/// negocio ([direccionNegocio]) o una de las adicionales. [elegidaId] marca
/// la actual (`null`: la del negocio). Devuelve la decisión; `null` si se
/// cerró sin elegir.
Future<EleccionDireccion?> mostrarHojaElegirDireccion(
  BuildContext context, {
  required String? direccionNegocio,
  required String? elegidaId,
}) {
  return showModalBottomSheet<EleccionDireccion>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    builder: (_) => _HojaElegirDireccion(
      direccionNegocio: direccionNegocio?.trim() ?? '',
      elegidaId: elegidaId,
    ),
  );
}

class _HojaElegirDireccion extends ConsumerWidget {
  const _HojaElegirDireccion({
    required this.direccionNegocio,
    required this.elegidaId,
  });

  final String direccionNegocio;
  final String? elegidaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (:lectura, :direcciones) = observarDirecciones(ref);
    final textos = Theme.of(context).textTheme;
    final suave = textos.bodyMedium?.copyWith(color: ColoresApp.textoSuave);
    final sinNegocio = direccionNegocio.isEmpty;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text(
                '¿A dónde enviamos tu pedido?',
                style: textos.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            _Opcion(
              icono: Icons.storefront_outlined,
              titulo: 'Dirección del negocio',
              detalle: sinNegocio
                  ? 'Sin dirección registrada'
                  : direccionNegocio,
              elegida: elegidaId == null && !sinNegocio,
              // Sin dirección del negocio no hay a dónde enviar: se completa.
              alTocar: () => Navigator.pop(
                context,
                sinNegocio
                    ? const EditarDireccionNegocio()
                    : const EntregarEn(null),
              ),
            ),
            if (direcciones != null)
              for (final direccion in direcciones)
                _Opcion(
                  icono: Icons.location_on_outlined,
                  titulo: direccion.etiqueta,
                  detalle: direccion.direccion,
                  elegida: direccion.id == elegidaId,
                  alTocar: () => Navigator.pop(context, EntregarEn(direccion)),
                )
            else if (lectura.mostrarError)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'No pudimos cargar tus otras direcciones.',
                        style: textos.bodyMedium?.copyWith(
                          color: ColoresApp.error,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          ref.invalidate(direccionesEntregaProvider),
                      child: const Text('Reintentar'),
                    ),
                  ],
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text('Cargando tus otras direcciones…', style: suave),
              ),
            const Divider(height: 16, color: ColoresApp.borde),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Editar la dirección del negocio'),
              onTap: () =>
                  Navigator.pop(context, const EditarDireccionNegocio()),
            ),
            ListTile(
              leading: const Icon(Icons.add_location_alt_outlined),
              title: const Text('Administrar direcciones'),
              onTap: () =>
                  Navigator.pop(context, const AdministrarDirecciones()),
            ),
          ],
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
    required this.elegida,
    required this.alTocar,
  });

  final IconData icono;
  final String titulo;
  final String detalle;
  final bool elegida;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      selected: elegida,
      leading: Icon(icono),
      title: Text(titulo, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(detalle),
      trailing: elegida
          ? const Icon(Icons.check_circle, color: ColoresApp.azul)
          : null,
      onTap: alTocar,
    );
  }
}
