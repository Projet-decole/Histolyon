import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../core/carte_dessinee/goutte_pin.dart';
import 'mouvement.dart';
import 'pastille_pin.dart';

/// Une étape du parcours sur la carte (CAP-D3.4 R5) : la goutte d'un pin, avec
/// son numéro. Claire tant qu'elle n'est pas lue, pleine ensuite, comme le
/// tracé ; l'étape courante est pleine et plus grande.
class PastilleEtape extends StatelessWidget {
  const PastilleEtape({
    super.key,
    required this.numero,
    required this.titre,
    required this.lue,
    required this.courante,
    required this.onTap,
  });

  final int numero;
  final String titre;
  final bool lue;
  final bool courante;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pleine = lue || courante;
    return Semantics(
      button: true,
      selected: courante,
      label: 'Étape $numero, $titre${lue ? ', lue' : ''}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.lightImpact(); // TOK-HAP-LEGER
          onTap();
        },
        child: SizedBox.square(
          dimension: taillePastille,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: AnimatedScale(
              // MOUVEMENT.md : étape courante agrandie sur sa pointe.
              scale: courante ? 1.4 : 1,
              alignment: Alignment.bottomCenter,
              duration: dureeAdaptee(context, dureeStandard),
              curve: courbeApparition,
              child: GouttePin(
                couleur: pleine ? TOK_COLOR_PRIMARY : TOK_COLOR_BLANC_NARRATIF,
                contour: pleine ? TOK_COLOR_BLANC_NARRATIF : TOK_COLOR_PRIMARY,
                enfant: Text(
                  '$numero',
                  // La goutte ne grandit pas avec le texte du téléphone.
                  textScaler: TextScaler.noScaling,
                  style: TOK_TYPO_UI_SM.copyWith(
                    color: pleine
                        ? TOK_COLOR_BLANC_NARRATIF
                        : TOK_COLOR_PRIMARY_FONCE,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
