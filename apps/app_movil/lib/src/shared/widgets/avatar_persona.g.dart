// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'avatar_persona.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// URL pública de la foto guardada en la ruta dada del bucket `avatares`;
/// `null` si no se puede mostrar. Las pruebas lo reemplazan para no pedir
/// nada a la red.

@ProviderFor(urlAvatar)
final urlAvatarProvider = UrlAvatarProvider._();

/// URL pública de la foto guardada en la ruta dada del bucket `avatares`;
/// `null` si no se puede mostrar. Las pruebas lo reemplazan para no pedir
/// nada a la red.

final class UrlAvatarProvider
    extends
        $FunctionalProvider<
          String? Function(String ruta),
          String? Function(String ruta),
          String? Function(String ruta)
        >
    with $Provider<String? Function(String ruta)> {
  /// URL pública de la foto guardada en la ruta dada del bucket `avatares`;
  /// `null` si no se puede mostrar. Las pruebas lo reemplazan para no pedir
  /// nada a la red.
  UrlAvatarProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'urlAvatarProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$urlAvatarHash();

  @$internal
  @override
  $ProviderElement<String? Function(String ruta)> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  String? Function(String ruta) create(Ref ref) {
    return urlAvatar(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? Function(String ruta) value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String? Function(String ruta)>(
        value,
      ),
    );
  }
}

String _$urlAvatarHash() => r'7a7a9f315b0a3a1addcc9004eebc236304c712ee';
