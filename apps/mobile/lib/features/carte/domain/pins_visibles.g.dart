// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pins_visibles.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Tous les pins plaçables sur la carte. Pas de nouvel essai : relire le
/// même contenu embarqué donnerait le même échec.

@ProviderFor(pinsCarte)
final pinsCarteProvider = PinsCarteProvider._();

/// Tous les pins plaçables sur la carte. Pas de nouvel essai : relire le
/// même contenu embarqué donnerait le même échec.

final class PinsCarteProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<PinCarte>>,
          List<PinCarte>,
          FutureOr<List<PinCarte>>
        >
    with $FutureModifier<List<PinCarte>>, $FutureProvider<List<PinCarte>> {
  /// Tous les pins plaçables sur la carte. Pas de nouvel essai : relire le
  /// même contenu embarqué donnerait le même échec.
  PinsCarteProvider._()
    : super(
        from: null,
        argument: null,
        retry: _sansNouvelEssai,
        name: r'pinsCarteProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pinsCarteHash();

  @$internal
  @override
  $FutureProviderElement<List<PinCarte>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<PinCarte>> create(Ref ref) {
    return pinsCarte(ref);
  }
}

String _$pinsCarteHash() => r'a8362a215ff8bed48b61f30b3b57b27360764563';

/// Les pins à afficher : ceux de la plage choisie au slider (CF2).

@ProviderFor(pinsVisibles)
final pinsVisiblesProvider = PinsVisiblesProvider._();

/// Les pins à afficher : ceux de la plage choisie au slider (CF2).

final class PinsVisiblesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<PinCarte>>,
          List<PinCarte>,
          FutureOr<List<PinCarte>>
        >
    with $FutureModifier<List<PinCarte>>, $FutureProvider<List<PinCarte>> {
  /// Les pins à afficher : ceux de la plage choisie au slider (CF2).
  PinsVisiblesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pinsVisiblesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pinsVisiblesHash();

  @$internal
  @override
  $FutureProviderElement<List<PinCarte>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<PinCarte>> create(Ref ref) {
    return pinsVisibles(ref);
  }
}

String _$pinsVisiblesHash() => r'0a1804c638b0f832a4cf911daea8478b7e2c2698';

/// Le pin de l'aperçu (CAP-D2.4) : celui du pin courant de la session, ou
/// `null` sans pin courant ou s'il est introuvable (R9 : pas d'aperçu).

@ProviderFor(pinSelectionne)
final pinSelectionneProvider = PinSelectionneProvider._();

/// Le pin de l'aperçu (CAP-D2.4) : celui du pin courant de la session, ou
/// `null` sans pin courant ou s'il est introuvable (R9 : pas d'aperçu).

final class PinSelectionneProvider
    extends
        $FunctionalProvider<
          AsyncValue<PinCarte?>,
          PinCarte?,
          FutureOr<PinCarte?>
        >
    with $FutureModifier<PinCarte?>, $FutureProvider<PinCarte?> {
  /// Le pin de l'aperçu (CAP-D2.4) : celui du pin courant de la session, ou
  /// `null` sans pin courant ou s'il est introuvable (R9 : pas d'aperçu).
  PinSelectionneProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pinSelectionneProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pinSelectionneHash();

  @$internal
  @override
  $FutureProviderElement<PinCarte?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<PinCarte?> create(Ref ref) {
    return pinSelectionne(ref);
  }
}

String _$pinSelectionneHash() => r'9501e10f219eb3d8980387115d016eee57002837';
