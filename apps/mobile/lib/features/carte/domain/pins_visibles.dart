import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/models/failure.dart';
import '../../../core/session/session_providers.dart';
import '../data/pins_carte_repository.dart';
import 'frise_epoques.dart';

export '../data/pins_carte_repository.dart' show PinCarte;

part 'pins_visibles.g.dart';

/// Les pins de [pins] rattachés à une époque de [plage] (CAP-D2.1 R6).
/// Une plage nulle couvre toute la frise, comme au lancement (DEC-112).
List<PinCarte> pinsDansPlage(
  List<PinCarte> pins,
  FriseEpoques frise,
  PlageEpoques? plage,
) {
  final i = frise.indices(plage);
  final slugs = frise.slugsDans(i.depuis, i.jusqua).toSet();
  return [
    for (final p in pins)
      if (p.epoques.any(slugs.contains)) p,
  ];
}

/// Tous les pins plaçables sur la carte. Pas de nouvel essai : relire le
/// même contenu embarqué donnerait le même échec.
@Riverpod(keepAlive: true, retry: _sansNouvelEssai)
Future<List<PinCarte>> pinsCarte(Ref ref) async {
  final resultat = await ref.watch(pinsCarteRepositoryProvider).pins();
  return switch (resultat) {
    Ok(:final value) => value,
    Err(:final failure) => throw failure,
  };
}

/// Les pins à afficher : ceux de la plage choisie au slider (CF2).
@riverpod
Future<List<PinCarte>> pinsVisibles(Ref ref) async {
  final pins = await ref.watch(pinsCarteProvider.future);
  final frise = await ref.watch(friseProvider.future);
  return pinsDansPlage(pins, frise, ref.watch(plageEpoquesSelectionProvider));
}

Duration? _sansNouvelEssai(int essai, Object erreur) => null;

/// Le pin de l'aperçu (CAP-D2.4) : celui du pin courant de la session, ou
/// `null` sans pin courant ou s'il est introuvable (R9 : pas d'aperçu).
@riverpod
Future<PinCarte?> pinSelectionne(Ref ref) async {
  final slug = ref.watch(pinCourantProvider);
  if (slug == null) return null;
  final pins = await ref.watch(pinsCarteProvider.future);
  return pins.where((p) => p.slug == slug).firstOrNull;
}
