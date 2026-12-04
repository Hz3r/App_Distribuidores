import 'package:core/core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../shared/fechas.dart';
import '../../../../shared/tema_app.dart';
import '../../domain/textos_pedido.dart';
import 'etiqueta_estado.dart';

/// Un pedido en "Mis pedidos": número, fecha (y quién lo hizo, si fue otra
/// persona), productos y total, estado, y
/// los botones "Repetir" y "Ver detalle". [ahora] sirve para escribir "Hoy"
/// en la fecha.
class TarjetaPedido extends StatelessWidget {
  const TarjetaPedido({
    required this.pedido,
    required this.ahora,
    required this.alRepetir,
    required this.alVerDetalle,
    this.autor,
    super.key,
  });

  final Pedido pedido;
  final DateTime ahora;
  final VoidCallback alRepetir;
  final VoidCallback alVerDetalle;

  /// Quién lo hizo, si no fue quien mira ("Por Ana Torres"); `null` no
  /// muestra nada.
  final String? autor;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final unidades = unidadesDe(pedido);
    // Los dos botones, del mismo alto y con las mismas esquinas.
    final forma = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radioApp),
    );
    const alto = Size.fromHeight(44);
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radioApp),
        side: const BorderSide(color: ColoresApp.borde),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: alVerDetalle,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      'Pedido #${pedido.numero}',
                      style: textos.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(child: EtiquetaEstado(estado: pedido.estado)),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                autor == null
                    ? fechaCorta(pedido.creadoEn, ahora: ahora)
                    : '${fechaCorta(pedido.creadoEn, ahora: ahora)} · $autor',
                style: textos.bodyMedium?.copyWith(
                  color: ColoresApp.textoSuave,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '$unidades ${unidades == 1 ? 'producto' : 'productos'} · '
                '${pedido.totalCentimos.formatoSoles}',
                style: textos.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: alto,
                        shape: forma,
                      ),
                      onPressed: alRepetir,
                      child: const Text('Repetir'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: alto,
                        shape: forma,
                      ),
                      onPressed: alVerDetalle,
                      child: const Text('Ver detalle'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
