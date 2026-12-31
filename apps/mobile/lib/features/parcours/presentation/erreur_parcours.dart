import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

/// Le contenu ne se lit pas : un message et « Réessayer ».
class ErreurParcours extends StatelessWidget {
  const ErreurParcours({super.key, required this.onReessayer});

  final VoidCallback onReessayer;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Erreur de chargement', style: TOK_TYPO_UI_LG),
        const SizedBox(height: TOK_SPACE_MD),
        OutlinedButton(onPressed: onReessayer, child: const Text('Réessayer')),
      ],
    ),
  );
}
