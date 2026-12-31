// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'suivi_parcours.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// La dernière fin du parcours, rappelée sur sa fiche (CAP-D3.3). Relue de
/// l'historique local, donc connue aussi après une fermeture de l'app. Une
/// lecture en échec ne montre aucun rappel.

@ProviderFor(derniereFin)
final derniereFinProvider = DerniereFinFamily._();

/// La dernière fin du parcours, rappelée sur sa fiche (CAP-D3.3). Relue de
/// l'historique local, donc connue aussi après une fermeture de l'app. Une
/// lecture en échec ne montre aucun rappel.

final class DerniereFinProvider
    extends
        $FunctionalProvider<
          AsyncValue<FinPrecedente?>,
          FinPrecedente?,
          FutureOr<FinPrecedente?>
        >
    with $FutureModifier<FinPrecedente?>, $FutureProvider<FinPrecedente?> {
  /// La dernière fin du parcours, rappelée sur sa fiche (CAP-D3.3). Relue de
  /// l'historique local, donc connue aussi après une fermeture de l'app. Une
  /// lecture en échec ne montre aucun rappel.
  DerniereFinProvider._({
    required DerniereFinFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'derniereFinProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$derniereFinHash();

  @override
  String toString() {
    return r'derniereFinProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<FinPrecedente?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<FinPrecedente?> create(Ref ref) {
    final argument = this.argument as String;
    return derniereFin(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is DerniereFinProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$derniereFinHash() => r'c13d22bc6f370564203143b37f107bc2d0b40d2f';

/// La dernière fin du parcours, rappelée sur sa fiche (CAP-D3.3). Relue de
/// l'historique local, donc connue aussi après une fermeture de l'app. Une
/// lecture en échec ne montre aucun rappel.

final class DerniereFinFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<FinPrecedente?>, String> {
  DerniereFinFamily._()
    : super(
        retry: null,
        name: r'derniereFinProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// La dernière fin du parcours, rappelée sur sa fiche (CAP-D3.3). Relue de
  /// l'historique local, donc connue aussi après une fermeture de l'app. Une
  /// lecture en échec ne montre aucun rappel.

  DerniereFinProvider call(String parcoursId) =>
      DerniereFinProvider._(argument: parcoursId, from: this);

  @override
  String toString() => r'derniereFinProvider';
}

/// Fait vivre le parcours en pas à pas manuel (CAP-D3.4, CAP-D3.5, DEC-123).
/// Il tient à jour `parcoursActif` et `etapeCourante` de la session et place le
/// slider sur l'époque de l'étape, écrit l'historique local, et garde sur
/// l'appareil de quoi reprendre.

@ProviderFor(SuiviParcours)
final suiviParcoursProvider = SuiviParcoursProvider._();

/// Fait vivre le parcours en pas à pas manuel (CAP-D3.4, CAP-D3.5, DEC-123).
/// Il tient à jour `parcoursActif` et `etapeCourante` de la session et place le
/// slider sur l'époque de l'étape, écrit l'historique local, et garde sur
/// l'appareil de quoi reprendre.
final class SuiviParcoursProvider
    extends $NotifierProvider<SuiviParcours, EtatParcours> {
  /// Fait vivre le parcours en pas à pas manuel (CAP-D3.4, CAP-D3.5, DEC-123).
  /// Il tient à jour `parcoursActif` et `etapeCourante` de la session et place le
  /// slider sur l'époque de l'étape, écrit l'historique local, et garde sur
  /// l'appareil de quoi reprendre.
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

String _$suiviParcoursHash() => r'b12ca5e34f05d416cb697e60ae7a02b887596588';

/// Fait vivre le parcours en pas à pas manuel (CAP-D3.4, CAP-D3.5, DEC-123).
/// Il tient à jour `parcoursActif` et `etapeCourante` de la session et place le
/// slider sur l'époque de l'étape, écrit l'historique local, et garde sur
/// l'appareil de quoi reprendre.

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
