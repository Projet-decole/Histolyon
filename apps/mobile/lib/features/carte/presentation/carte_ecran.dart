import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/frise_epoques.dart';
import 'attribution_carte.dart';
import 'fond_carte.dart';
import 'slider_epoques.dart';

/// Surface S1 (D1) : carte de Lyon, slider d'époques, pins.
///
/// La carte occupe tout l'écran, sans barre de titre (maquette
/// ECR-CARTE-PRINCIPALE--nominal_charge) ; le slider d'époques (#108) et
/// l'attribution flottent par-dessus.
class CarteEcran extends ConsumerWidget {
  const CarteEcran({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final frise = ref.watch(friseProvider);
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: FondCarte()),
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              top: false,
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
                  // CF4 : visible en permanence, même sans tuiles ni époques.
                  const AttributionCarte(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
