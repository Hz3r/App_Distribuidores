import 'package:freezed_annotation/freezed_annotation.dart';

part 'config_tema.freezed.dart';
part 'config_tema.g.dart';

/// Personalización visual del distribuidor. Colores en formato `#RRGGBB`.
/// Todos los campos tienen valor por defecto: la BD crea el distribuidor con
/// `config_tema = '{}'` y ese JSON vacío tiene que leerse sin fallar.
///
/// Logo y colores de arriba son la marca general: la del panel y, si no hay
/// [app], también la de la app de los clientes. Con [app] (modo individual),
/// la app usa esa otra marca. El nombre comercial es uno solo.
@freezed
abstract class ConfigTema with _$ConfigTema {
  const factory ConfigTema({
    @Default('') String nombre,
    String? logoUrl,
    @Default('#1F3A5F') String colorPrimario,
    @Default('#F2A900') String colorSecundario,

    /// Marca propia de la app de los clientes. Sin ella, la app usa la de
    /// arriba. Si es null no se escribe la clave.
    @JsonKey(includeIfNull: false) MarcaApp? app,
  }) = _ConfigTema;

  const ConfigTema._();

  factory ConfigTema.fromJson(Map<String, dynamic> json) =>
      _$ConfigTemaFromJson(json);

  /// Si el panel y la app tienen marcas distintas.
  bool get esIndividual => app != null;

  /// Logo y colores que debe usar la app de los clientes.
  MarcaApp get marcaDeLaApp =>
      app ??
      MarcaApp(
        logoUrl: logoUrl,
        colorPrimario: colorPrimario,
        colorSecundario: colorSecundario,
      );
}

/// Logo y colores de la app de los clientes cuando son distintos de los del
/// panel (`config_tema.app`). Mismos valores por defecto que [ConfigTema].
@freezed
abstract class MarcaApp with _$MarcaApp {
  const factory MarcaApp({
    String? logoUrl,
    @Default('#1F3A5F') String colorPrimario,
    @Default('#F2A900') String colorSecundario,
  }) = _MarcaApp;

  factory MarcaApp.fromJson(Map<String, dynamic> json) =>
      _$MarcaAppFromJson(json);
}
