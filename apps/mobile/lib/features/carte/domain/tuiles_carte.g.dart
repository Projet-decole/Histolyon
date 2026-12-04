// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tuiles_carte.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Chemin local du fichier de tuiles de Lyon (CAP-D1.1, R6). Un échec est
/// levé en `Failure` (état d'erreur du fond de carte) ; pas de nouvel essai
/// automatique : relire le même fichier embarqué donnerait le même échec.

@ProviderFor(cheminTuiles)
final cheminTuilesProvider = CheminTuilesProvider._();

/// Chemin local du fichier de tuiles de Lyon (CAP-D1.1, R6). Un échec est
/// levé en `Failure` (état d'erreur du fond de carte) ; pas de nouvel essai
/// automatique : relire le même fichier embarqué donnerait le même échec.

final class CheminTuilesProvider
    extends $FunctionalProvider<AsyncValue<String>, String, FutureOr<String>>
    with $FutureModifier<String>, $FutureProvider<String> {
  /// Chemin local du fichier de tuiles de Lyon (CAP-D1.1, R6). Un échec est
  /// levé en `Failure` (état d'erreur du fond de carte) ; pas de nouvel essai
  /// automatique : relire le même fichier embarqué donnerait le même échec.
  CheminTuilesProvider._()
    : super(
        from: null,
        argument: null,
        retry: _sansNouvelEssai,
        name: r'cheminTuilesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cheminTuilesHash();

  @$internal
  @override
  $FutureProviderElement<String> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<String> create(Ref ref) {
    return cheminTuiles(ref);
  }
}

String _$cheminTuilesHash() => r'f7349acd033d6b79f8521b3bdd08eff9a371a311';
