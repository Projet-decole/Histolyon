import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import '../icones/icone.dart';
import '../trace/projection.dart';
import 'carte_dessinee.dart';
import 'page_sur_carte.dart';

/// Le lieu vu de près, en tête de son récit (DEC-124) : la place d'une future
/// photo. La goutte porte l'icône de catégorie, ou le [numero] d'une étape.
class LieuEnOuverture extends StatelessWidget {
  const LieuEnOuverture({
    super.key,
    required this.titre,
    required this.lieu,
    required this.categorieSlug,
    this.numero,
    this.segments = const [],
    this.avancement = 0,
  });

  final String titre;
  final PointTrace lieu;
  final String categorieSlug;
  final int? numero;

  /// Le chemin qui arrive et celui qui part, pour une étape.
  final List<List<PointTrace>> segments;
  final double avancement;

  @override
  Widget build(BuildContext context) => CarteDessinee(
    libelle: 'Carte du lieu : $titre',
    cadrage: [lieu],
    segments: segments,
    avancement: avancement,
    reperes: [
      (
        lieu: lieu,
        pleine: true,
        grande: true,
        signe: switch (numero) {
          final n? => signeNumero(n),
          null => (encre) => switch (Icone.pourCategorie(categorieSlug)) {
            final icone? => IconeApp(
              icone,
              taille: TailleIcone.xs,
              couleur: encre,
            ),
            null => const SizedBox.shrink(),
          },
        },
      ),
    ],
    marges: EdgeInsets.only(
      top: MediaQuery.paddingOf(context).top,
      bottom: BordDeFeuille.hauteur,
    ),
  );
}

/// Catégorie et époques d'un lieu, sur une ligne, avec l'icône de la
/// catégorie (DEC-124).
class LigneLieu extends StatelessWidget {
  const LigneLieu({
    super.key,
    required this.categorie,
    required this.categorieSlug,
    required this.epoques,
  });

  final String categorie;
  final String categorieSlug;
  final List<String> epoques;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (Icone.pourCategorie(categorieSlug) case final icone?) ...[
        IconeApp(
          icone,
          taille: TailleIcone.md,
          couleur: TOK_COLOR_PRIMARY_FONCE,
        ),
        const SizedBox(width: TOK_SPACE_SM),
      ],
      Expanded(
        child: Text(
          [categorie, ...epoques].join(' · '),
          style: TOK_TYPO_UI_MD.copyWith(color: TOK_COLOR_TEXTE_SECONDAIRE),
        ),
      ),
    ],
  );
}
