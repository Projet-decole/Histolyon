// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pins_carte_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(pinsCarteRepository)
final pinsCarteRepositoryProvider = PinsCarteRepositoryProvider._();

final class PinsCarteRepositoryProvider
    extends
        $FunctionalProvider<
          PinsCarteRepository,
          PinsCarteRepository,
          PinsCarteRepository
        >
    with $Provider<PinsCarteRepository> {
  PinsCarteRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pinsCarteRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pinsCarteRepositoryHash();

  @$internal
  @override
  $ProviderElement<PinsCarteRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PinsCarteRepository create(Ref ref) {
    return pinsCarteRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PinsCarteRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PinsCarteRepository>(value),
    );
  }
}

String _$pinsCarteRepositoryHash() =>
    r'b1f00b07d4bc22dd4afdd6c2ad897d2508a70222';
