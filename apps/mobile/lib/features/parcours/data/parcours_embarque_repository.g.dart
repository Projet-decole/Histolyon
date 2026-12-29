// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'parcours_embarque_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(parcoursEmbarqueRepository)
final parcoursEmbarqueRepositoryProvider =
    ParcoursEmbarqueRepositoryProvider._();

final class ParcoursEmbarqueRepositoryProvider
    extends
        $FunctionalProvider<
          ParcoursEmbarqueRepository,
          ParcoursEmbarqueRepository,
          ParcoursEmbarqueRepository
        >
    with $Provider<ParcoursEmbarqueRepository> {
  ParcoursEmbarqueRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'parcoursEmbarqueRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$parcoursEmbarqueRepositoryHash();

  @$internal
  @override
  $ProviderElement<ParcoursEmbarqueRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ParcoursEmbarqueRepository create(Ref ref) {
    return parcoursEmbarqueRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ParcoursEmbarqueRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ParcoursEmbarqueRepository>(value),
    );
  }
}

String _$parcoursEmbarqueRepositoryHash() =>
    r'4cf560bb8dd28dc0d057f84a5900f91cc6935185';
