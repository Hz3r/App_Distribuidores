import 'package:app_movil/modulo.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:panel_web/app.dart';

import 'src/zona/elegir_zona_screen.dart';
import 'src/zona/zona.dart';
import 'src/zona/zona_providers.dart';

/// Raíz de la app única: un solo ingreso (el de la app del cliente) y, según
/// la cuenta, la app del cliente o el panel del distribuidor. Cada una
/// conserva sus rutas y su tema; aquí solo se elige cuál se muestra.
class AppUnica extends ConsumerWidget {
  const AppUnica({
    this.cliente = const AppMovil(),
    this.panel = const PanelWeb(),
    super.key,
  });

  final Widget cliente;
  final Widget panel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(zonaActualProvider)) {
      Zona.cliente => KeyedSubtree(
        key: const ValueKey(Zona.cliente),
        child: cliente,
      ),
      Zona.panel => KeyedSubtree(key: const ValueKey(Zona.panel), child: panel),
      Zona.elegir => MaterialApp(
        key: const ValueKey(Zona.elegir),
        title: 'Distribuidores',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1F6FEB)),
        ),
        home: const ElegirZonaScreen(),
      ),
    };
  }
}
