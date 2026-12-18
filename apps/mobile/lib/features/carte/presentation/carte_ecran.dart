import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/route_names.dart';
import '../../../core/session/session_providers.dart';
import '../domain/frise_epoques.dart';
import '../domain/pins_visibles.dart';
import 'panneau_apercu.dart';
import 'attribution_carte.dart';
import 'au_dessus_de_la_carte.dart';
import 'fond_carte.dart';
import 'slider_epoques.dart';

/// Surface S1 (D1) : carte de Lyon, slider d'époques, pins.
///
/// La carte occupe tout l'écran, sans barre de titre (maquette
/// ECR-CARTE-PRINCIPALE--nominal_charge) ; le slider d'époques (#108) et
/// l'attribution flottent par-dessus. Le toucher d'un pin ouvre son aperçu
/// en bas de l'écran, à la place du slider (CAP-D2.4) ; le retour Android le
/// referme avant de quitter la carte.
class CarteEcran extends ConsumerWidget {
  const CarteEcran({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final frise = ref.watch(friseProvider);
    final pin = ref.watch(pinSelectionneProvider).value;
    void fermer() => ref.read(pinCourantProvider.notifier).definir(null);
    return PopScope(
      canPop: pin == null,
      onPopInvokedWithResult: (aQuitte, _) {
        if (!aQuitte) fermer();
      },
      child: Scaffold(
        body: Stack(
          children: [
            const Positioned.fill(child: FondCarte()),
            Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                top: false,
                // Sur le web, glisser le slider ne déplace plus la carte
                // (#230).
                child: AuDessusDeLaCarte(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      switch (frise) {
                        AsyncData(:final value) => SliderEpoques(frise: value),
                        AsyncError() => const Text(
                          'Les époques sont indisponibles.',
                        ),
                        _ => const SizedBox.shrink(),
                      },
                      // CF4 : visible en permanence, même sans tuiles ni
                      // époques.
                      const AttributionCarte(),
                    ],
                  ),
                ),
              ),
            ),
            // L'aperçu monte par-dessus le slider (CAP-D2.4).
            Positioned.fill(
              child: PanneauApercu(
                pin: pin,
                onFermer: fermer,
                onDeplier: (p) => context.pushNamed<void>(
                  RouteNames.pin,
                  pathParameters: {'slug': p.slug},
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
