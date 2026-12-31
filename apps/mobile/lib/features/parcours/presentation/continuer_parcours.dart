import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/route_names.dart';
import '../domain/suivi_parcours.dart';

/// « Continuer la balade », ou « Terminer la balade » sur la dernière étape
/// (DEC-123) : la même action dans le panneau et au pied du récit. Elle
/// ramène à la carte, ou ouvre la fin.
class BoutonContinuer extends ConsumerWidget {
  const BoutonContinuer({super.key, required this.etat});

  final EnCours etat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final derniere = etat.progression.derniere;
    return FilledButton(
      onPressed: () {
        ref.read(suiviParcoursProvider.notifier).continuer();
        if (derniere) {
          HapticFeedback.heavyImpact(); // TOK-HAP-NET
          context.goNamed(RouteNames.parcoursFin);
        } else {
          HapticFeedback.lightImpact(); // TOK-HAP-LEGER
          context.goNamed(RouteNames.carte);
        }
      },
      child: Text(derniere ? 'Terminer la balade' : 'Continuer la balade'),
    );
  }
}
