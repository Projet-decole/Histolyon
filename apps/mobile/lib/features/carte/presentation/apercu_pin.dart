import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import '../../../core/carte_dessinee/lieu_en_ouverture.dart';
import '../domain/pins_visibles.dart';

/// Contenu de l'aperçu rapide d'un pin (COMP-APERCU-RAPIDE-PIN, CAP-D2.4) :
/// poignée, titre, catégorie, époque, teaser et « Voir le récit » (R3,
/// DEC-34) ; sans vignette au MVP (DEC-115). Tout tient sans défilement : le
/// teaser s'arrête en ellipse (R4). Le panneau qui le porte, le fait monter
/// et le laisse tirer est `PanneauApercu`.
class ApercuPin extends StatelessWidget {
  const ApercuPin({
    super.key,
    required this.pin,
    required this.onPoignee,
    required this.onVoirRecit,
    this.mention,
    this.depliement = 0,
    this.cleLigne,
    this.cleTitre,
  });

  final PinCarte pin;

  /// Mention discrète (CAP-D2.4 R7), ou aucune.
  final String? mention;

  /// Toucher de la poignée : déplie le récit, comme une feuille iOS.
  final VoidCallback onPoignee;

  /// « Voir le récit » : le panneau se déplie jusqu'à la consultation.
  final VoidCallback onVoirRecit;

  /// De 0 (aperçu) à 1 (déplié). Dès que le panneau se déplie, le titre et
  /// la catégorie sont dessinés par le panneau, qui les fait glisser vers leur
  /// place dans la fiche : ici ils s'effacent, comme le teaser et le bouton.
  final double depliement;

  /// Repères du panneau pour mesurer la place du titre et de la catégorie.
  final Key? cleLigne;
  final Key? cleTitre;

  /// Teaser, bouton et poignée s'effacent sur la première moitié du geste.
  double get _fondu => (1 - depliement * 2).clamp(0, 1);

  /// Titre et catégorie passent au panneau dès que le geste commence.
  double get _enTete => depliement > 0 ? 0 : 1;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: 'Aperçu : ${pin.titre}',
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
          Opacity(
            opacity: _fondu,
            child: _Poignee(onTap: onPoignee),
          ),
          // Titre puis catégorie, dans l'ordre de la fiche : au dépliement, chacun
          // glisse droit vers sa place, sans croiser l'autre.
          Opacity(
            opacity: _enTete,
            child: Text(key: cleTitre, pin.titre, style: TOK_TYPO_DISPLAY_MD),
          ),
          const SizedBox(height: TOK_SPACE_SM),
          Opacity(
            opacity: _enTete,
            child: LignePin(key: cleLigne, pin: pin),
          ),
          if (mention case final mention?) ...[
            const SizedBox(height: TOK_SPACE_MD),
            Opacity(
              opacity: _fondu,
              child: Text(
                mention,
                style: TOK_TYPO_UI_MD.copyWith(
                  color: TOK_COLOR_TEXTE_SECONDAIRE,
                ),
              ),
            ),
          ],
          const SizedBox(height: TOK_SPACE_MD),
          if (pin.teaser.isNotEmpty) ...[
            Opacity(
              opacity: _fondu,
              child: Text(
                pin.teaser.trim(),
                style: TOK_TYPO_BODY_MD.copyWith(
                  color: TOK_COLOR_TEXTE_SECONDAIRE,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
          const SizedBox(height: TOK_SPACE_XL),
          Opacity(
            opacity: _fondu,
            child: FilledButton(
              onPressed: onVoirRecit,
              child: const Text('Voir le récit'),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Poignée du panneau (grabber) : montre qu'on peut le tirer ; au toucher,
/// elle déplie le récit.
class _Poignee extends StatelessWidget {
  const _Poignee({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Déplier le récit',
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: const SizedBox(
        height: TOK_SPACE_XL + TOK_SPACE_SM,
        child: Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: TOK_COLOR_TEXTE_TERTIAIRE,
              borderRadius: BorderRadius.all(Radius.circular(TOK_RADIUS_PILL)),
            ),
            child: SizedBox(
              width: TOK_SPACE_XXL + TOK_SPACE_XS,
              height: TOK_SPACE_XS,
            ),
          ),
        ),
      ),
    ),
  );
}

/// La catégorie et les époques d'un pin, sur une ligne, comme dans la fiche.
class LignePin extends StatelessWidget {
  const LignePin({super.key, required this.pin});

  final PinCarte pin;

  @override
  Widget build(BuildContext context) => LigneLieu(
    categorie: pin.categorie,
    categorieSlug: pin.categorieSlug,
    epoques: pin.epoqueLibelles,
  );
}
