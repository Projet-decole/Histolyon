import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/icones/icone.dart';
import '../../../core/router/route_names.dart';
import '../domain/pins_visibles.dart';

/// Vitesse de glissement vers le bas au-delà de laquelle l'aperçu se ferme.
const _vitesseFermeture = 300.0;

/// Aperçu rapide d'un pin (COMP-APERCU-RAPIDE-PIN, CAP-D2.4) : panneau posé
/// en bas de la carte, qui reste visible et manipulable derrière (R1).
/// Catégorie, époque, titre, teaser et « Voir le récit » (R3, DEC-34) ; sans
/// vignette au MVP (DEC-115). Se ferme par la poignée ou en glissant vers le
/// bas (R5). Tout tient sans défilement : le teaser s'arrête en ellipse (R4).
class ApercuPin extends StatelessWidget {
  const ApercuPin({super.key, required this.pin, required this.onFermer});

  final PinCarte pin;
  final VoidCallback onFermer;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onVerticalDragEnd: (fin) {
      if ((fin.primaryVelocity ?? 0) > _vitesseFermeture) onFermer();
    },
    onVerticalDragUpdate: (maj) {
      if (maj.delta.dy > TOK_SPACE_XL) onFermer();
    },
    child: Semantics(
      container: true,
      explicitChildNodes: true,
      label: 'Aperçu : ${pin.titre}',
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: TOK_COLOR_BLANC_NARRATIF,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(TOK_RADIUS_LG),
          ),
          boxShadow: [TOK_SHADOW_MD],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            TOK_SPACE_LG,
            0,
            TOK_SPACE_LG,
            TOK_SPACE_LG,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Poignee(onFermer: onFermer),
              Wrap(
                spacing: TOK_SPACE_SM,
                runSpacing: TOK_SPACE_SM,
                children: [
                  _Chip(
                    pin.categorie,
                    icone: Icone.pourCategorie(pin.categorieSlug),
                  ),
                  for (final e in pin.epoqueLibelles) _Chip(e),
                ],
              ),
              const SizedBox(height: TOK_SPACE_LG),
              Text(pin.titre, style: TOK_TYPO_DISPLAY_MD),
              if (pin.teaser.isNotEmpty) ...[
                const SizedBox(height: TOK_SPACE_SM),
                Text(
                  pin.teaser.trim(),
                  style: TOK_TYPO_BODY_MD.copyWith(
                    color: TOK_COLOR_TEXTE_SECONDAIRE,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: TOK_SPACE_XL),
              FilledButton(
                onPressed: () => context.pushNamed(
                  RouteNames.pin,
                  pathParameters: {'slug': pin.slug},
                ),
                child: const Text('Voir le récit'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Poignée du panneau : indique le geste de fermeture, et ferme au toucher.
class _Poignee extends StatelessWidget {
  const _Poignee({required this.onFermer});

  final VoidCallback onFermer;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: "Fermer l'aperçu",
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onFermer,
      child: const SizedBox(
        height: TOK_SPACE_XL + TOK_SPACE_SM,
        child: Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: TOK_COLOR_TEXTE_SECONDAIRE,
              borderRadius: BorderRadius.all(Radius.circular(TOK_RADIUS_PILL)),
            ),
            child: SizedBox(width: TOK_SPACE_XXL, height: TOK_SPACE_XS),
          ),
        ),
      ),
    ),
  );
}

/// COMP-CHIP-CATEGORIE / COMP-CHIP-EPOQUE, en affichage seul au MVP.
class _Chip extends StatelessWidget {
  const _Chip(this.libelle, {this.icone});

  final String libelle;

  /// Icône de catégorie en 20 px (ICONES.md R2) ; aucune pour une époque.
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
            couleur: TOK_COLOR_TEXTE_PRINCIPAL,
          ),
          const SizedBox(width: TOK_SPACE_XS),
        ],
        Text(libelle, style: TOK_TYPO_UI_MD),
      ],
    ),
  );
}
