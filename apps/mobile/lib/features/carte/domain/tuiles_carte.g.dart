// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tuiles_carte.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Adresses des tuiles de Lyon et des glyphes (CAP-D1.1, R6, DEC-119). Un échec est
/// levé en `Failure` (état d'erreur du fond de carte) ; pas de nouvel essai
/// automatique : relire le même fichier embarqué donnerait le même échec.

@ProviderFor(sourcesCarte)
final sourcesCarteProvider = SourcesCarteProvider._();

/// Adresses des tuiles de Lyon et des glyphes (CAP-D1.1, R6, DEC-119). Un échec est
/// levé en `Failure` (état d'erreur du fond de carte) ; pas de nouvel essai
/// automatique : relire le même fichier embarqué donnerait le même échec.

final class SourcesCarteProvider
    extends
        $FunctionalProvider<
          AsyncValue<SourcesCarte>,
          SourcesCarte,
          FutureOr<SourcesCarte>
        >
    with $FutureModifier<SourcesCarte>, $FutureProvider<SourcesCarte> {
  /// Adresses des tuiles de Lyon et des glyphes (CAP-D1.1, R6, DEC-119). Un échec est
  /// levé en `Failure` (état d'erreur du fond de carte) ; pas de nouvel essai
  /// automatique : relire le même fichier embarqué donnerait le même échec.
  SourcesCarteProvider._()
    : super(
        from: null,
        argument: null,
        retry: _sansNouvelEssai,
        name: r'sourcesCarteProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sourcesCarteHash();

  @$internal
  @override
  $FutureProviderElement<SourcesCarte> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<SourcesCarte> create(Ref ref) {
    return sourcesCarte(ref);
  }
}

String _$sourcesCarteHash() => r'31345012613bdf67f7666e1abddf4d02cb802c75';
