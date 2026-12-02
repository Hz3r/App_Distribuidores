// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'elegir_imagen.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Cómo se elige una imagen; las pruebas lo reemplazan para no abrir nada.

@ProviderFor(elegirImagen)
final elegirImagenProvider = ElegirImagenProvider._();

/// Cómo se elige una imagen; las pruebas lo reemplazan para no abrir nada.

final class ElegirImagenProvider
    extends $FunctionalProvider<ElegirImagen, ElegirImagen, ElegirImagen>
    with $Provider<ElegirImagen> {
  /// Cómo se elige una imagen; las pruebas lo reemplazan para no abrir nada.
  ElegirImagenProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'elegirImagenProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$elegirImagenHash();

  @$internal
  @override
  $ProviderElement<ElegirImagen> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ElegirImagen create(Ref ref) {
    return elegirImagen(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ElegirImagen value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ElegirImagen>(value),
    );
  }
}

String _$elegirImagenHash() => r'882eec9b494be87fe5c3d6a6e5e5230c1fe37997';
