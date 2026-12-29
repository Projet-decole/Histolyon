// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'historique_parcours_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Gardé en mémoire : c'est lui qui tient la file des écritures.

@ProviderFor(historiqueParcoursRepository)
final historiqueParcoursRepositoryProvider =
    HistoriqueParcoursRepositoryProvider._();

/// Gardé en mémoire : c'est lui qui tient la file des écritures.

final class HistoriqueParcoursRepositoryProvider
    extends
        $FunctionalProvider<
          HistoriqueParcoursRepository,
          HistoriqueParcoursRepository,
          HistoriqueParcoursRepository
        >
    with $Provider<HistoriqueParcoursRepository> {
  /// Gardé en mémoire : c'est lui qui tient la file des écritures.
  HistoriqueParcoursRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'historiqueParcoursRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$historiqueParcoursRepositoryHash();

  @$internal
  @override
  $ProviderElement<HistoriqueParcoursRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  HistoriqueParcoursRepository create(Ref ref) {
    return historiqueParcoursRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HistoriqueParcoursRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HistoriqueParcoursRepository>(value),
    );
  }
}

String _$historiqueParcoursRepositoryHash() =>
    r'82655b41de6aa641d075cc92ec0c1f2de777ef9b';
