import 'dart:async';

import 'package:flutter/widgets.dart';

/// Attend que plus aucun écran ne couvre la carte : au pied d'un récit,
/// « Continuer » la découvre en fondu, et un trajet parti trop tôt ne se
/// verrait pas.
Future<void> carteDecouverte(BuildContext context) async {
  // La carte vit dans la pile de son onglet ; les écrans qui la couvrent sont
  // empilés au-dessus des onglets.
  final pile = Navigator.maybeOf(context);
  final page = pile == null ? null : ModalRoute.of(pile.context);
  final couvertures = [
    ModalRoute.of(context)?.secondaryAnimation,
    page?.secondaryAnimation,
  ];
  for (final couverture in couvertures) {
    if (couverture == null || couverture.isDismissed) continue;
    final libre = Completer<void>();
    void ecouter(AnimationStatus etat) {
      if (etat.isDismissed && !libre.isCompleted) libre.complete();
    }

    couverture.addStatusListener(ecouter);
    await libre.future;
    couverture.removeStatusListener(ecouter);
  }
}
