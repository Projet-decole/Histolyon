import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/widgets.dart';

import '../../../core/icones/icone.dart';

/// COMP-CHIP-EPOQUE et COMP-TAG-PROVENANCE, en affichage seul : la même
/// pilule que dans la fiche d'un pin.
class Puce extends StatelessWidget {
  const Puce(this.libelle, {super.key, this.icone});

  final String libelle;
  final Icone? icone;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: TOK_SPACE_MD,
      vertical: TOK_SPACE_XS,
    ),
    decoration: BoxDecoration(
      color: TOK_COLOR_FOND_SECONDAIRE,
      borderRadius: BorderRadius.circular(TOK_RADIUS_PILL),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icone case final icone?) ...[
          IconeApp(
            icone,
            taille: TailleIcone.md,
            couleur: TOK_COLOR_PRIMARY_FONCE,
          ),
          const SizedBox(width: TOK_SPACE_XS),
        ],
        Flexible(child: Text(libelle, style: TOK_TYPO_UI_MD)),
      ],
    ),
  );
}
