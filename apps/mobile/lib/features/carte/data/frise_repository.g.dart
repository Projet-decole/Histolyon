// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'frise_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(friseRepository)
final friseRepositoryProvider = FriseRepositoryProvider._();

final class FriseRepositoryProvider
    extends
        $FunctionalProvider<FriseRepository, FriseRepository, FriseRepository>
    with $Provider<FriseRepository> {
  FriseRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'friseRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$friseRepositoryHash();

  @$internal
  @override
  $ProviderElement<FriseRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  FriseRepository create(Ref ref) {
    return friseRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FriseRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FriseRepository>(value),
    );
  }
}

String _$friseRepositoryHash() => r'cda37c27d2dba73f956764fea14f5cc2bbbdbc27';
