import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/session/session_providers.dart';
import '../domain/frise_epoques.dart';
import '../domain/pins_visibles.dart';
import 'apercu_pin.dart';
import 'attribution_carte.dart';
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
              child: pin != null
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // CF4 : visible en permanence, aperçu ouvert compris.
                        const AttributionCarte(),
                        ApercuPin(pin: pin, onFermer: fermer),
                      ],
                    )
                  : SafeArea(
                      top: false,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          switch (frise) {
                            AsyncData(:final value) => SliderEpoques(
                              frise: value,
                            ),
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
          ],
        ),
      ),
    );
  }
}
