---
id: COMP-SLIDER-EPOQUE
type: composant
titre: "Slider d’époque"
statut: mvp
priorite: coeur
jalon: JAL-FU2
liens:
  composants: [COMP-LIBELLE-TEXTE]
  ecrans: [ECR-CARTE-PRINCIPALE]
  decisions: [DEC-07, DEC-08, DEC-112]
  capacites: [CAP-D1.2]
anciens_ids: [comp-slider-epoque]
sources:
  - conception/10-composants/03-fonctionnels.yaml:172
  - conception/10-composants/03-fonctionnels.yaml:698
budget_tokens: 800
derniere_verif: 2026-12-02
---

## Rôle
Navigateur temporel : deux poignées délimitent une plage d’époques, le relâchement cale la poignée déplacée sur une époque (DEC-112). C’est la source primaire de la plage sélectionnée. Superposées, les deux poignées n’en font plus qu’une.

## Variantes et états
- Orientation : horizontale ou verticale (fixée par l’écran).
- États : repos, glissé, calage, pilotage automatique ; poignées distinctes ou superposées.
- Transitions : repos vers glissé au contact d’une poignée ; glissé vers calage au relâchement ; calage vers repos à l’époque la plus proche. Depuis des poignées superposées, un glissé vers la droite déplace « jusqu’à », vers la gauche « depuis ». Repos vers pilotage automatique quand un parcours impose une époque. Le contact de la poignée l’emporte sur le pilotage automatique (DEC-07).

## Composition
- `titre_periode` (0 ou 1, en haut à gauche, estompé si la plage déborde sur plusieurs périodes), `plage_courante` (1) : COMP-LIBELLE-TEXTE.
- `poignee_depuis`, `poignee_jusqua` : superposées quand la plage tient en une époque.
- Les époques viennent de `content/epoques/*.yaml` (DEC-111), les périodes de `content/periodes/*.yaml` (DEC-112). Chaque époque occupe la même largeur.

## Tokens
TOK-MAP-SLIDER-VERS-AXES-CARTE, TOK-CHO-CALAGE-EPOQUE, TOK-CHO-PILOTAGE-AUTOMATIQUE-EPOQUE, TOK-TMP-THROTTLE-DRAG-SLIDER.

## Interactions natives
Pendant le glissé, la plage affichée suit le doigt ; le fond change en fondu si la période de la plage change. Au calage, la plage est fixée et les pins sont rechargés. Quand un parcours est actif, la plage se place sur l’époque de l’étape courante, sans interdire le déplacement manuel. Zoom de la frise : CAP-D1.2 R12 et R13 (ticket suivant).

## Remarque Figma
Aucun nœud référencé. Libellé d’époque long : troncature ou taille adaptée.
