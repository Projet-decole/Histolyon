import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../domain/regroupement_pins.dart';
import 'pastille_pin.dart';

/// Un cluster de pins proches (COMP-CLUSTER-DENSITE) : rond à la couleur
/// éditoriale, compteur au centre (99+ au-delà, DEC-114). Le toucher
/// rapproche la vue (R10).
class PastilleCluster extends StatelessWidget {
  const PastilleCluster({super.key, required this.nombre, required this.onTap});

  final int nombre;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '$nombre lieux, toucher pour rapprocher',
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.lightImpact(); // TOK-HAP-LEGER
        onTap();
      },
      child: SizedBox.square(
        dimension: taillePastille,
        child: Center(
          child: DecoratedBox(
            decoration: const BoxDecoration(
              color: TOK_COLOR_PIN_EDITORIAL,
              shape: BoxShape.circle,
              border: Border.fromBorderSide(
                BorderSide(color: TOK_COLOR_BLANC_NARRATIF, width: 2),
              ),
              boxShadow: [TOK_SHADOW_MD],
            ),
            child: SizedBox.square(
              dimension: TOK_SPACE_XXL + TOK_SPACE_XS,
              child: Center(
                child: Text(
                  libelleCompteur(nombre),
                  style: TOK_TYPO_UI_SM.copyWith(
                    color: TOK_COLOR_BLANC_NARRATIF,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
