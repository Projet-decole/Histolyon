// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'catalogue_parcours.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Les parcours publiés (CAP-D3.2). Un échec est levé en `Failure` (état
/// d'erreur de l'écran, « Réessayer »).
///
/// Pas de nouvel essai automatique : relire le même contenu embarqué donnerait
/// le même échec.

@ProviderFor(catalogueParcours)
final catalogueParcoursProvider = CatalogueParcoursProvider._();

/// Les parcours publiés (CAP-D3.2). Un échec est levé en `Failure` (état
/// d'erreur de l'écran, « Réessayer »).
///
/// Pas de nouvel essai automatique : relire le même contenu embarqué donnerait
/// le même échec.

final class CatalogueParcoursProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Parcours>>,
          List<Parcours>,
          FutureOr<List<Parcours>>
        >
    with $FutureModifier<List<Parcours>>, $FutureProvider<List<Parcours>> {
  /// Les parcours publiés (CAP-D3.2). Un échec est levé en `Failure` (état
  /// d'erreur de l'écran, « Réessayer »).
  ///
  /// Pas de nouvel essai automatique : relire le même contenu embarqué donnerait
  /// le même échec.
  CatalogueParcoursProvider._()
    : super(
        from: null,
        argument: null,
        retry: _sansNouvelEssai,
        name: r'catalogueParcoursProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$catalogueParcoursHash();

  @$internal
  @override
  $FutureProviderElement<List<Parcours>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Parcours>> create(Ref ref) {
    return catalogueParcours(ref);
  }
}

String _$catalogueParcoursHash() => r'4f505be9c16538befe853d4818f8191241c4c8bc';
