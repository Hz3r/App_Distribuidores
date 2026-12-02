import 'package:core/core.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../shared/lectura_vigente.dart';
import '../../pedidos/presentation/pedidos_providers.dart';
import '../data/avisos_pago_repositorio_supabase.dart';
import '../domain/avisos_pago_repositorio.dart';

part 'comprobantes_providers.g.dart';

/// Repositorio inyectable; las pruebas lo reemplazan con un doble.
///
/// Es el único lugar de `presentation` de los comprobantes que construye la
/// implementación de `data`.
@Riverpod(keepAlive: true)
AvisosPagoRepositorio avisosPagoRepositorio(Ref ref) =>
    AvisosPagoRepositorioSupabase(supabase);

/// Los comprobantes que la bodega envió por el pedido [pedidoId], del más
/// reciente al más antiguo. Se vuelven a leer cada vez que se vuelve a leer
/// el pedido (al deslizar hacia abajo en su detalle). Sin reintentos
/// automáticos.
@Riverpod(retry: sinReintentos)
Future<List<ComprobantePago>> comprobantesDePedido(
  Ref ref,
  String pedidoId,
) async {
  await ref.watch(pedidoPorIdProvider(pedidoId).future);
  return ref.watch(avisosPagoRepositorioProvider).dePedido(pedidoId);
}
