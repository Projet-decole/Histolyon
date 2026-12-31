import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import '../../../core/icones/icone.dart';

/// Le slider d'époques replié pendant un parcours (DEC-123) : l'époque
/// affichée ; la toucher ouvre le slider à la place du panneau, la retoucher
/// rend le panneau.
class PastilleEpoque extends StatelessWidget {
  const PastilleEpoque({
    super.key,
    required this.libelle,
    required this.ouverte,
    required this.onTap,
  });

  final String libelle;
  final bool ouverte;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    expanded: ouverte,
    label: 'Époque affichée : $libelle',
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: TOK_SPACE_XXXL),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              color: TOK_COLOR_BLANC_NARRATIF,
              borderRadius: BorderRadius.all(Radius.circular(TOK_RADIUS_PILL)),
              boxShadow: [TOK_SHADOW_MD],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: TOK_SPACE_MD,
                vertical: TOK_SPACE_SM,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const IconeApp(
                    Icone.uiCalendrier,
                    taille: TailleIcone.md,
                    couleur: TOK_COLOR_TEXTE_SECONDAIRE,
                  ),
                  const SizedBox(width: TOK_SPACE_SM),
                  Flexible(
                    child: Text(
                      ouverte ? 'Revenir au parcours' : libelle,
                      style: TOK_TYPO_UI_MD,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
