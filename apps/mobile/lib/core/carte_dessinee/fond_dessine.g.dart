// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'fond_dessine.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Le fond, lu une fois. Sans lui (fichier illisible), les dessins gardent
/// leur tracé et leurs étapes sur un fond uni.
///
/// Le cache est ici, pas dans l'AssetBundle : voir `ChargeurContenu`.

@ProviderFor(fondDessine)
final fondDessineProvider = FondDessineProvider._();

/// Le fond, lu une fois. Sans lui (fichier illisible), les dessins gardent
/// leur tracé et leurs étapes sur un fond uni.
///
/// Le cache est ici, pas dans l'AssetBundle : voir `ChargeurContenu`.

final class FondDessineProvider
    extends
        $FunctionalProvider<
          AsyncValue<FondDessine>,
          FondDessine,
          FutureOr<FondDessine>
        >
    with $FutureModifier<FondDessine>, $FutureProvider<FondDessine> {
  /// Le fond, lu une fois. Sans lui (fichier illisible), les dessins gardent
  /// leur tracé et leurs étapes sur un fond uni.
  ///
  /// Le cache est ici, pas dans l'AssetBundle : voir `ChargeurContenu`.
  FondDessineProvider._()
    : super(
        from: null,
        argument: null,
        retry: _sansNouvelEssai,
        name: r'fondDessineProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$fondDessineHash();

  @$internal
  @override
  $FutureProviderElement<FondDessine> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<FondDessine> create(Ref ref) {
    return fondDessine(ref);
  }
}

String _$fondDessineHash() => r'5e4da3921fdfdaadf7597eb0d8e7addd274d459a';
