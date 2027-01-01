---
id: ECR-PARCOURS-EN-COURS-TERRAIN
type: ecran
titre: "Parcours en cours (pas à pas)"
statut: mvp
priorite: important
jalon: JAL-FU3
liens:
  capacites: [CAP-D3.5, CAP-D3.4, CAP-D1.2]
  flux: [FLX-C5, FLX-E3, FLX-C8]
  composants: [COMP-INFO-PROGRESS-ETAPE, COMP-ITEM-LISTE-ETAPE, COMP-BUTTON-PRIMARY, COMP-BUTTON-SECONDARY, COMP-BUTTON-TERTIARY, COMP-DIALOGUE-CONFIRMATION]
  entites: [ENT-PARCOURS, ENT-ETAPE, ENT-HISTORIQUE-DE-VISITE]
  decisions: [DEC-05, DEC-07, DEC-09, DEC-40, DEC-123, DEC-124, DEC-125]
anciens_ids: [E-PARCOURS-EN-COURS-TERRAIN]
sources:
  - conception/07-ecrans/parcours/05-en-cours-terrain.yaml:16
  - conception/07-ecrans/parcours/07-saut-etape.yaml:16
  - conception/08-contenu/04-microcopy-grand-public.yaml:476
images:
  - {etat: nominal, fichier: img/ECR-PARCOURS-EN-COURS-TERRAIN--nominal@2x.png, node_figma: ""}
budget_tokens: 2000
derniere_verif: 2026-10-24
---

## Rôle
Montre où l’on en est et mène à l’étape, sans quitter la carte (CAP-D3.5, DEC-123). C’est la surface Carte avec un panneau posé en bas, pas une page à part. L’id garde « TERRAIN » pour la traçabilité : il n’y a ni géolocalisation ni proximité (DEC-05).

## Composition
1. **Carte** : tracé (COMP-TRACE-PARCOURS), étapes numérotées, autres lieux estompés.
2. **Pastille d’époque**, en haut à droite : l’époque affichée ; la toucher ouvre le slider, la retoucher le replie.
3. **Panneau replié** : poignée, « Étape n sur Y » (COMP-INFO-PROGRESS-ETAPE), titre du pin, introduction d’étape si elle existe, une seule action (COMP-BUTTON-PRIMARY).
4. **Panneau déplié**, tiré vers le haut ou par sa poignée : la liste des étapes (COMP-ITEM-LISTE-ETAPE), puis « Arrêter la balade » (COMP-BUTTON-TERTIARY).

## États
- **étape à lire** — action « Lire l’histoire ».
- **étape lue** — mention « Lue », action « Continuer la balade ».
- **dernière étape lue** — action « Terminer la balade » (ECR-PARCOURS-FIN-CELEBRATION).
- **en route** — pendant le trajet : « En route vers », le titre et l’avancée, sans action.
- **lieu hors du parcours touché** — son aperçu passe devant le panneau ; le fermer rend le panneau.

## Interactions
- « Lire l’histoire » → consultation du pin, étape lue dès l’ouverture (FLX-E3). Le retour garde la même étape.
- « Continuer la balade » → étape suivante courante ; la carte suit le chemin jusqu’au pin (TOK-CHO-TRAJET-ETAPE), le slider suit l’époque (DEC-07).
- Toucher une étape, sur la carte ou dans la liste → elle devient courante, avec le même trajet, en avant comme en arrière (FLX-C8, DEC-125). Toucher dans la liste l’étape courante déjà lue rouvre son histoire.
- « Arrêter la balade » → dialogue ; si confirmé, parcours abandonné, la carte retrouve son état d’avant.

## Libellés de l’écran
« Étape {n} sur {total} », « Lire l’histoire », « Continuer la balade », « Terminer la balade », « Lue », « En route vers », « Voir les étapes », « Replier les étapes », « Arrêter la balade ». Dialogue : « Arrêter la balade ? », « Vous pourrez la recommencer depuis l’onglet Parcours. », « Arrêter », « Annuler ».

## Hors MVP
- Géolocalisation, position, alerte et indication de proximité (DEC-05).
- Mode canapé (E-PARCOURS-EN-COURS-CANAPE) et bascule terrain/canapé.
- Pause, déviation, durée écoulée, hors-ligne (CAP-D3.10, DEC-04).
- Sélecteur de saut E-PARCOURS-SAUT-ETAPE (DEC-40).
- Audio persistant, mode présentation.
