// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'fiche_parcours.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Le parcours du MVP (CAP-D3.3). Un échec est levé en `Failure` (état
/// d'erreur de l'écran, « Réessayer »).
///
/// Pas de nouvel essai automatique : relire le même contenu embarqué donnerait
/// le même échec.

@ProviderFor(ficheParcours)
final ficheParcoursProvider = FicheParcoursProvider._();

/// Le parcours du MVP (CAP-D3.3). Un échec est levé en `Failure` (état
/// d'erreur de l'écran, « Réessayer »).
///
/// Pas de nouvel essai automatique : relire le même contenu embarqué donnerait
/// le même échec.

final class FicheParcoursProvider
    extends
        $FunctionalProvider<AsyncValue<Parcours>, Parcours, FutureOr<Parcours>>
    with $FutureModifier<Parcours>, $FutureProvider<Parcours> {
  /// Le parcours du MVP (CAP-D3.3). Un échec est levé en `Failure` (état
  /// d'erreur de l'écran, « Réessayer »).
  ///
  /// Pas de nouvel essai automatique : relire le même contenu embarqué donnerait
  /// le même échec.
  FicheParcoursProvider._()
    : super(
        from: null,
        argument: null,
        retry: _sansNouvelEssai,
        name: r'ficheParcoursProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$ficheParcoursHash();

  @$internal
  @override
  $FutureProviderElement<Parcours> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Parcours> create(Ref ref) {
    return ficheParcours(ref);
  }
}

String _$ficheParcoursHash() => r'5056eb7f1540d7715b12257290d74244cb4b0249';
