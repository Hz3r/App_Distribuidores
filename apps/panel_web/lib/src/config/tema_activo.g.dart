// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tema_activo.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Tema del panel en este momento: con los colores de la marca del
/// distribuidor al que se entró, o los del diseño mientras no se entra a
/// ninguno (ingreso y elección de negocio).
///
/// Cambia solo al guardar otros colores en Configuración → Marca, sin volver
/// a entrar.

@ProviderFor(temaActivo)
final temaActivoProvider = TemaActivoProvider._();

/// Tema del panel en este momento: con los colores de la marca del
/// distribuidor al que se entró, o los del diseño mientras no se entra a
/// ninguno (ingreso y elección de negocio).
///
/// Cambia solo al guardar otros colores en Configuración → Marca, sin volver
/// a entrar.

final class TemaActivoProvider
    extends $FunctionalProvider<ThemeData, ThemeData, ThemeData>
    with $Provider<ThemeData> {
  /// Tema del panel en este momento: con los colores de la marca del
  /// distribuidor al que se entró, o los del diseño mientras no se entra a
  /// ninguno (ingreso y elección de negocio).
  ///
  /// Cambia solo al guardar otros colores en Configuración → Marca, sin volver
  /// a entrar.
  TemaActivoProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'temaActivoProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$temaActivoHash();

  @$internal
  @override
  $ProviderElement<ThemeData> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ThemeData create(Ref ref) {
    return temaActivo(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ThemeData value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ThemeData>(value),
    );
  }
}

String _$temaActivoHash() => r'aeca7376054f3cf258db60d516bd5ec2ea92d1f9';
