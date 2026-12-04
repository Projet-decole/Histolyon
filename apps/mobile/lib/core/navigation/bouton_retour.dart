import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../icones/icone.dart';
import '../router/route_names.dart';

/// Bouton retour des écrans plein écran (planche « headers ») : pastille
/// parchemin foncé, flèche Lucide. Il dépile l'écran ; ouvert par un lien
/// direct, sans rien derrière, il ramène à la carte, pour qu'une sortie
/// existe toujours (revue `apple-design`, DEC-113).
class BoutonRetour extends StatelessWidget {
  const BoutonRetour({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Retour',
    icon: const PastilleIcone(Icone.uiRetour),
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
  });

  final Icone icone;
  final Color fond;

  @override
  Widget build(BuildContext context) => Container(
    width: TOK_SPACE_XXL + TOK_SPACE_SM,
    height: TOK_SPACE_XXL + TOK_SPACE_SM,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: fond, shape: BoxShape.circle),
    child: IconeApp(icone, couleur: TOK_COLOR_TEXTE_PRINCIPAL),
  );
}
