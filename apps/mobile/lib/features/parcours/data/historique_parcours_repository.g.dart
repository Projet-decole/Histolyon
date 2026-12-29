// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'historique_parcours_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(historiqueParcoursRepository)
final historiqueParcoursRepositoryProvider =
    HistoriqueParcoursRepositoryProvider._();

final class HistoriqueParcoursRepositoryProvider
    extends
        $FunctionalProvider<
          HistoriqueParcoursRepository,
          HistoriqueParcoursRepository,
          HistoriqueParcoursRepository
        >
    with $Provider<HistoriqueParcoursRepository> {
  HistoriqueParcoursRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'historiqueParcoursRepositoryProvider',
        isAutoDispose: true,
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
    r'7dcb5640ac537365f9f0f2b82496c705c4d1bfa9';
