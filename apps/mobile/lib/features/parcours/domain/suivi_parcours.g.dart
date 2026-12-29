// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'suivi_parcours.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Fait vivre le parcours en pas à pas manuel (CAP-D3.4, CAP-D3.5). Il tient
/// à jour `parcoursActif` et `etapeCourante` de la session, que les autres
/// features lisent, et écrit l'historique local.
///
/// Gardé en mémoire tant que l'app est ouverte ; la reprise après une
/// fermeture de l'app n'est pas décidée (QO-301).

@ProviderFor(SuiviParcours)
final suiviParcoursProvider = SuiviParcoursProvider._();

/// Fait vivre le parcours en pas à pas manuel (CAP-D3.4, CAP-D3.5). Il tient
/// à jour `parcoursActif` et `etapeCourante` de la session, que les autres
/// features lisent, et écrit l'historique local.
///
/// Gardé en mémoire tant que l'app est ouverte ; la reprise après une
/// fermeture de l'app n'est pas décidée (QO-301).
final class SuiviParcoursProvider
    extends $NotifierProvider<SuiviParcours, EtatParcours> {
  /// Fait vivre le parcours en pas à pas manuel (CAP-D3.4, CAP-D3.5). Il tient
  /// à jour `parcoursActif` et `etapeCourante` de la session, que les autres
  /// features lisent, et écrit l'historique local.
  ///
  /// Gardé en mémoire tant que l'app est ouverte ; la reprise après une
  /// fermeture de l'app n'est pas décidée (QO-301).
  SuiviParcoursProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'suiviParcoursProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$suiviParcoursHash();

  @$internal
  @override
  SuiviParcours create() => SuiviParcours();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(EtatParcours value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<EtatParcours>(value),
    );
  }
}

String _$suiviParcoursHash() => r'cf97efbfaede746912e516e70ccd288fd2d5a9cb';

/// Fait vivre le parcours en pas à pas manuel (CAP-D3.4, CAP-D3.5). Il tient
/// à jour `parcoursActif` et `etapeCourante` de la session, que les autres
/// features lisent, et écrit l'historique local.
///
/// Gardé en mémoire tant que l'app est ouverte ; la reprise après une
/// fermeture de l'app n'est pas décidée (QO-301).

abstract class _$SuiviParcours extends $Notifier<EtatParcours> {
  EtatParcours build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<EtatParcours, EtatParcours>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<EtatParcours, EtatParcours>,
              EtatParcours,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
