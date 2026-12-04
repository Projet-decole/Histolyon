import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/frise_epoques.dart';
import 'slider_epoques.dart';

/// Surface S1 (D1) : carte de Lyon, slider d'époques, pins.
///
/// La carte elle-même arrive avec #98 ; le slider d'époques (#108) est déjà
/// posé en bas de l'écran.
class CarteEcran extends ConsumerWidget {
  const CarteEcran({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final frise = ref.watch(friseProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Carte')),
      body: Stack(
        children: [
          const Center(child: Text('Carte — à venir')),
          // Le slider flotte au-dessus du fond de carte (maquette).
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              top: false,
              child: switch (frise) {
                AsyncData(:final value) => SliderEpoques(frise: value),
                AsyncError() => const Text('Les époques sont indisponibles.'),
                _ => const SizedBox.shrink(),
              },
            ),
          ),
        ],
      ),
    );
  }
}
