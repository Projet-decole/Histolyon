import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/icones/icone.dart';
import '../../../core/router/route_names.dart';
import '../domain/pins_visibles.dart';
import 'goutte_pin.dart';

/// Zone de toucher d'un pin : 48 points, la cible minimale recommandée.
const double taillePastille = TOK_SPACE_XXXL;

/// Un pin sur la carte (COMP-PIN) : goutte à la couleur de la provenance
/// (R4, tous éditoriaux au MVP), icône de sa catégorie (R3, repli sur
/// l'icône de lieu), nom accessible « catégorie, lieu » (R12). La pointe de
/// la goutte est en bas de la zone de toucher, sur le lieu.
class PastillePin extends StatelessWidget {
  const PastillePin({super.key, required this.pin, this.onTap});

  final PinCarte pin;

  /// Par défaut, ouvre la fiche du pin.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '${pin.categorie}, ${pin.titre}',
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap:
          onTap ??
          () => context.pushNamed(
            RouteNames.pin,
            pathParameters: {'slug': pin.slug},
          ),
      child: SizedBox.square(
        dimension: taillePastille,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: GouttePin(
            couleur: TOK_COLOR_PIN_EDITORIAL,
            enfant: IconeApp(
              Icone.pourCategorie(pin.categorieSlug) ?? Icone.uiLieu,
              taille: TailleIcone.xs,
              couleur: TOK_COLOR_BLANC_NARRATIF,
            ),
          ),
        ),
      ),
    ),
  );
}
