// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'frise_epoques.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// La frise du slider (CAP-D1.2). Un échec de lecture est levé en `Failure`
/// (état d'erreur de l'écran) ; pas de nouvel essai automatique : relire le
/// même contenu embarqué donnerait le même échec.

@ProviderFor(frise)
final friseProvider = FriseProvider._();

/// La frise du slider (CAP-D1.2). Un échec de lecture est levé en `Failure`
/// (état d'erreur de l'écran) ; pas de nouvel essai automatique : relire le
/// même contenu embarqué donnerait le même échec.

final class FriseProvider
    extends
        $FunctionalProvider<
          AsyncValue<FriseEpoques>,
          FriseEpoques,
          FutureOr<FriseEpoques>
        >
    with $FutureModifier<FriseEpoques>, $FutureProvider<FriseEpoques> {
  /// La frise du slider (CAP-D1.2). Un échec de lecture est levé en `Failure`
  /// (état d'erreur de l'écran) ; pas de nouvel essai automatique : relire le
  /// même contenu embarqué donnerait le même échec.
  FriseProvider._()
    : super(
        from: null,
        argument: null,
        retry: _sansNouvelEssai,
        name: r'friseProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$friseHash();

  @$internal
  @override
  $FutureProviderElement<FriseEpoques> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<FriseEpoques> create(Ref ref) {
    return frise(ref);
  }
}

String _$friseHash() => r'26fd0217291658ae707d55e2badb7009cebe6a35';
