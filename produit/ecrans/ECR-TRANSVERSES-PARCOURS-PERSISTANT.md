---
id: ECR-TRANSVERSES-PARCOURS-PERSISTANT
type: ecran
titre: "Surface persistante du parcours en cours"
statut: mvp
priorite: important
jalon: JAL-FU3
liens:
  capacites: [CAP-D3.4, CAP-D3.5]
  flux: [FLX-C5]
  composants: [COMP-SURFACE-PERSISTANTE-PARCOURS, COMP-INDICATEUR-PROGRESSION, COMP-DIALOGUE-CONFIRMATION]
  entites: [ENT-PARCOURS, ENT-ETAPE, ENT-HISTORIQUE-DE-VISITE]
  decisions: [DEC-05, DEC-07, DEC-40, DEC-123]
anciens_ids: [E-TRANSVERSES-PARCOURS-PERSISTANT]
sources:
  - conception/07-ecrans/transverses/02-parcours-persistant.yaml:15
images:
  - {etat: audio_et_parcours, fichier: img/ECR-TRANSVERSES-PARCOURS-PERSISTANT--audio_et_parcours@2x.png, node_figma: ""}
budget_tokens: 2000
derniere_verif: 2026-10-24
---

## Rôle
Barre qui reste visible sur les onglets Parcours et Profil tant qu’un parcours est en cours, et ramène d’un geste à l’étape courante. Sur la carte, le panneau du parcours la remplace (DEC-123).

## Composition
Une barre en pied d’écran (COMP-SURFACE-PERSISTANTE-PARCOURS), toute entière cliquable : numéro de l’étape, « Étape n sur Y », titre de l’étape courante.

## États
- **nominal** — parcours en cours, onglet Parcours ou Profil.
- **absente** — sur la carte, hors parcours, après la fin ou l’arrêt.

## Interactions
- Tap sur la barre → la carte, avec le panneau du parcours (FLX-C5).

## Libellés de l’écran
« Étape {n} sur {total} », titre de l’étape (vouvoiement d’interface, DEC-14).

## Hors MVP
- Indicateur de mode terrain/canapé (un seul mode, DEC-05).
- Provenance éditorial/communautaire/personnel (un seul parcours éditorial).
- Cohabitation avec l’audio persistant, le bandeau hors-ligne et le mode présentation.
- Pause, déviation, rappel (CAP-D3.10).
