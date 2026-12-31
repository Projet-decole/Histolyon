import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../icones/icone.dart';
import '../router/route_names.dart';

/// Bouton retour des écrans plein écran : disque blanc posé sur l'image
/// d'ouverture (DEC-124), flèche Lucide. Il dépile l'écran ; ouvert par un
/// lien direct, sans rien derrière, il ramène à la carte, pour qu'une sortie
/// existe toujours (revue `apple-design`, DEC-113).
class BoutonRetour extends StatelessWidget {
  const BoutonRetour({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Retour',
    padding: EdgeInsets.zero,
    icon: const PastilleIcone.posee(Icone.uiRetour),
    onPressed: () =>
        context.canPop() ? context.pop() : context.goNamed(RouteNames.carte),
  );
}

/// Une icône d'interface dans une pastille ronde parchemin foncé (retour,
/// fermeture, agrandissement), à l'intérieur d'une cible tactile de 48 dp.
/// Sur une surface déjà parchemin foncé, la pastille prend un [fond] clair.
class PastilleIcone extends StatelessWidget {
  const PastilleIcone(
    this.icone, {
    super.key,
    this.fond = TOK_COLOR_FOND_SECONDAIRE,
  }) : _posee = false;

  /// Posée sur une image ou sur la carte : blanche, ombrée, toute la cible.
  const PastilleIcone.posee(this.icone, {super.key})
    : fond = TOK_COLOR_BLANC_NARRATIF,
      _posee = true;

  final Icone icone;
  final Color fond;
  final bool _posee;

  @override
  Widget build(BuildContext context) {
    final taille = _posee ? TOK_SPACE_XXXL : TOK_SPACE_XXL + TOK_SPACE_SM;
    return Container(
      width: taille,
      height: taille,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fond,
        shape: BoxShape.circle,
        boxShadow: _posee ? const [TOK_SHADOW_MD] : null,
      ),
      child: IconeApp(icone, couleur: TOK_COLOR_TEXTE_PRINCIPAL),
    );
  }
}
