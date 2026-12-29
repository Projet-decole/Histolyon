import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/suivi_parcours.dart';

/// Demande confirmation, puis abandonne le parcours (CAP-D3.5 R12,
/// COMP-DIALOGUE-CONFIRMATION). Toucher à côté ne ferme pas le dialogue.
Future<void> proposerAbandon(BuildContext context, WidgetRef ref) async {
  // Pris avant l'attente : la barre qui demande l'abandon disparaît avec lui.
  final suivi = ref.read(suiviParcoursProvider.notifier);
  final messages = ScaffoldMessenger.of(context);
  final confirme = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      // Espace insécable : le « ? » ne passe pas seul à la ligne.
      title: const Text('Abandonner ce parcours\u00A0?'),
      content: const Text('Votre progression sur ce parcours sera perdue.'),
      actions: [
        OutlinedButton(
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
          child: const Text('Abandonner'),
        ),
      ],
    ),
  );
  if (confirme != true) return;
  suivi.abandonner();
  messages.showSnackBar(const SnackBar(content: Text('Parcours abandonné.')));
}
