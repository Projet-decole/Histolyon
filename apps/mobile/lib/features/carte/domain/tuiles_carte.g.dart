// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tuiles_carte.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(cheminTuiles)
final cheminTuilesProvider = CheminTuilesProvider._();

final class CheminTuilesProvider
    extends $FunctionalProvider<AsyncValue<String>, String, FutureOr<String>>
    with $FutureModifier<String>, $FutureProvider<String> {
  CheminTuilesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cheminTuilesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cheminTuilesHash();

  @$internal
  @override
  $FutureProviderElement<String> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<String> create(Ref ref) {
    return cheminTuiles(ref);
  }
}

String _$cheminTuilesHash() => r'659fccaf475e5f84081946379358e7ea5785d6ae';
