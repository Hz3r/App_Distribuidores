import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/rutas.dart';
import 'cuenta_providers.dart';

/// Abre "Pagos y deuda" con la deuda y los pagos al día: quien la mostraba
/// antes (Perfil) ya los leyó, y esa lectura puede ser vieja.
void abrirPagosYDeuda(BuildContext context, WidgetRef ref) {
  ref
    ..invalidate(estadoCuentaProvider)
    ..invalidate(listaPagosProvider);
  context.go(AppRutas.pagos);
}
