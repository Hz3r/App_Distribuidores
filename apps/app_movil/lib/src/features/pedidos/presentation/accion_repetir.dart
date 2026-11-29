import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/rutas.dart';
import '../../../shared/lectura_vigente.dart';
import '../../carrito/presentation/carrito_providers.dart';
import '../../catalogo/presentation/catalogo_providers.dart';
import '../../sesion/presentation/sesion_activa.dart';
import '../domain/repetir.dart';

const _avisoBloqueado =
    'Termina de comprobar tu pedido anterior antes de repetir.';
const _avisoSinCatalogo = 'No se pudo cargar el catálogo. Inténtalo de nuevo.';

/// "Repetir": suma al carrito lo que siga disponible de [pedido] (ver
/// [repetirPedido]) y lo dice. Si entró algo, lleva al carrito; si no, se
/// queda donde está. No hace nada, y avisa, si el carrito está bloqueado por
/// un envío por comprobar o si el catálogo vigente no está cargado.
void repetirEnCarrito(BuildContext context, WidgetRef ref, Pedido pedido) {
  final mensajero = ScaffoldMessenger.of(context);
  void avisar(String texto) => mensajero
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(texto)));

  if (ref.read(carritoBloqueadoProvider)) {
    avisar(_avisoBloqueado);
    return;
  }
  final identidad = identidadCatalogo(ref.read(membresiaActivaProvider));
  final lectura = ref.read(catalogoProvider);
  final catalogo = lectura.valorVigente(
    (c) => c.esDe(
      distribuidorId: identidad.distribuidorId,
      clienteNegocioId: identidad.clienteNegocioId,
    ),
  );
  if (catalogo == null) {
    // Un fallo se vuelve a pedir para que el próximo intento pueda servir.
    if (lectura.hasError && !lectura.isLoading) {
      ref.invalidate(catalogoProvider);
    }
    avisar(_avisoSinCatalogo);
    return;
  }

  final resultado = repetirPedido(
    pedido: pedido,
    catalogo: catalogo,
    carrito: ref.read(carritoActualProvider),
  );
  avisar(mensajeRepetir(resultado));
  if (resultado.agregados + resultado.ajustados == 0) return;
  ref.read(carritoActualProvider.notifier).reemplazar(resultado.carrito);
  context.go(AppRutas.carrito);
}
