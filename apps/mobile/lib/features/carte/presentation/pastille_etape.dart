import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../core/carte_dessinee/goutte_pin.dart';
import '../domain/trajet_etapes.dart';
import 'pastille_pin.dart';

/// Une étape du parcours sur la carte (CAP-D3.4 R5) : la goutte d'un pin, avec
/// son numéro. Claire tant qu'elle n'est pas lue, pleine ensuite, comme le
/// tracé ; celle où l'on est est pleine et plus grande. Pendant un trajet, le
/// pin visé attend le tracé pour répondre (TOK-CHO-TRAJET-ETAPE).
class PastilleEtape extends StatelessWidget {
  const PastilleEtape({
    super.key,
    required this.index,
    required this.titre,
    required this.lue,
    required this.courante,
    required this.onTap,
    this.position,
  });

  final int index;
  final String titre;
  final bool lue;

  /// Index de l'étape courante.
  final int courante;
  final VoidCallback onTap;
  final ValueListenable<PositionBalade?>? position;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: index == courante,
    label: 'Étape ${index + 1}, $titre${lue ? ', lue' : ''}',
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
          child: switch (position) {
            final p? => ValueListenableBuilder(
              valueListenable: p,
              builder: (_, valeur, _) => _goutte(valeur),
            ),
            null => _goutte(null),
          },
        ),
      ),
    ),
  );

  Widget _goutte(PositionBalade? p) {
    final echelle = echelleEtape(index, courante, p);
    final pleine = lue || echelle > 1;
    return Transform.scale(
      scale: echelle,
      alignment: Alignment.bottomCenter,
      child: GouttePin(
        couleur: pleine ? TOK_COLOR_PRIMARY : TOK_COLOR_BLANC_NARRATIF,
        contour: pleine ? TOK_COLOR_BLANC_NARRATIF : TOK_COLOR_PRIMARY,
        enfant: Text(
          '${index + 1}',
          // La goutte ne grandit pas avec le texte du téléphone.
          textScaler: TextScaler.noScaling,
          style: TOK_TYPO_UI_SM.copyWith(
            color: pleine ? TOK_COLOR_BLANC_NARRATIF : TOK_COLOR_PRIMARY_FONCE,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
