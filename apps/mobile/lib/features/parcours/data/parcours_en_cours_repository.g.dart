// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'parcours_en_cours_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Gardé en mémoire : c'est lui qui tient la file des écritures.

@ProviderFor(parcoursEnCoursRepository)
final parcoursEnCoursRepositoryProvider = ParcoursEnCoursRepositoryProvider._();

/// Gardé en mémoire : c'est lui qui tient la file des écritures.

final class ParcoursEnCoursRepositoryProvider
    extends
        $FunctionalProvider<
          ParcoursEnCoursRepository,
          ParcoursEnCoursRepository,
          ParcoursEnCoursRepository
        >
    with $Provider<ParcoursEnCoursRepository> {
  /// Gardé en mémoire : c'est lui qui tient la file des écritures.
  ParcoursEnCoursRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'parcoursEnCoursRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$parcoursEnCoursRepositoryHash();

  @$internal
  @override
  $ProviderElement<ParcoursEnCoursRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ParcoursEnCoursRepository create(Ref ref) {
    return parcoursEnCoursRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ParcoursEnCoursRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ParcoursEnCoursRepository>(value),
    );
  }
}

String _$parcoursEnCoursRepositoryHash() =>
    r'ed05acdb5e05982ac66a304b2c30e3efc8978b84';
