import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/route_names.dart';
import '../domain/pins_visibles.dart';

/// Zone de toucher d'un pin : 48 points, la cible minimale recommandée.
const double taillePastille = TOK_SPACE_XXXL;

/// Un pin sur la carte (COMP-PIN) : pastille à la couleur de la provenance
/// (R4, tous éditoriaux au MVP), nom accessible « catégorie, lieu » (R12).
/// Le toucher ouvre la fiche du pin ; l'aperçu rapide (CAP-D2.4, #133) la
/// remplacera. L'icône de catégorie (R3) arrive avec les icônes de la
/// charte (#135).
class PastillePin extends StatelessWidget {
  const PastillePin({super.key, required this.pin});

  final PinCarte pin;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '${pin.categorie}, ${pin.titre}',
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () =>
          context.pushNamed(RouteNames.pin, pathParameters: {'slug': pin.slug}),
      child: const SizedBox.square(
        dimension: taillePastille,
        child: Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: TOK_COLOR_PIN_EDITORIAL,
              shape: BoxShape.circle,
              border: Border.fromBorderSide(
                BorderSide(color: TOK_COLOR_BLANC_NARRATIF, width: 2),
              ),
              boxShadow: [TOK_SHADOW_SM],
            ),
            child: SizedBox.square(
              dimension: TOK_SPACE_XL,
              child: Icon(
                Icons.place,
                size: TOK_SPACE_LG,
                color: TOK_COLOR_BLANC_NARRATIF,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
