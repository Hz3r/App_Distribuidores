import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../features/sesion/presentation/control_acceso.dart';
import 'tema_panel.dart';

part 'tema_activo.g.dart';

/// Tema del panel en este momento: con los colores de la marca del
/// distribuidor al que se entró, o los del diseño mientras no se entra a
/// ninguno (ingreso y elección de negocio).
///
/// Cambia solo al guardar otros colores en Configuración → Marca, sin volver
/// a entrar.
@riverpod
ThemeData temaActivo(Ref ref) {
  final colores = ref.watch(
    membresiaActivaProvider.select((membresia) {
      final marca = membresia?.distribuidor?.configTema;
      return marca == null
          ? null
          : (marca.colorPrimario, marca.colorSecundario);
    }),
  );
  if (colores == null) return temaPanel();
  final (primario, secundario) = colores;
  return temaPanel(
    PaletaPanel.desde(primario: primario, secundario: secundario),
  );
}
