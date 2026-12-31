import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/suivi_parcours.dart';

/// Demande confirmation, puis arrête le parcours (CAP-D3.5 R12,
/// COMP-DIALOGUE-CONFIRMATION). Toucher à côté ne ferme pas le dialogue.
Future<void> proposerArret(BuildContext context, WidgetRef ref) async {
  // Pris avant l'attente : le panneau qui demande l'arrêt disparaît avec lui.
  final suivi = ref.read(suiviParcoursProvider.notifier);
  final confirme = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      // Espace insécable : le « ? » ne passe pas seul à la ligne.
      title: const Text('Arrêter la balade\u00A0?'),
      content: const Text(
        'Vous pourrez la recommencer depuis l’onglet Parcours.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Annuler'),
        ),
        FilledButton(
          style: const ButtonStyle(
            backgroundColor: WidgetStatePropertyAll(
              TOK_COLOR_FONCTIONNEL_ERREUR,
            ),
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Arrêter'),
        ),
      ],
    ),
  );
  if (confirme == true) suivi.arreter();
}
