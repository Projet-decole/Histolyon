// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tuiles_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(tuilesRepository)
final tuilesRepositoryProvider = TuilesRepositoryProvider._();

final class TuilesRepositoryProvider
    extends
        $FunctionalProvider<
          TuilesRepository,
          TuilesRepository,
          TuilesRepository
        >
    with $Provider<TuilesRepository> {
  TuilesRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tuilesRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tuilesRepositoryHash();

  @$internal
  @override
  $ProviderElement<TuilesRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TuilesRepository create(Ref ref) {
    return tuilesRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TuilesRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TuilesRepository>(value),
    );
  }
}

String _$tuilesRepositoryHash() => r'e89f3db5864211040c65b2b15f8c4e4680351634';
