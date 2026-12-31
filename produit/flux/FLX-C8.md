---
id: FLX-C8
type: flux
titre: "Sauter une étape"
statut: mvp
priorite: important
jalon: JAL-FU3
liens:
  ecrans: [ECR-PARCOURS-EN-COURS-TERRAIN]
  invariants: []
  decisions: [DEC-09, DEC-40, DEC-123]
anciens_ids: [C8]
sources:
  - conception/06-flows/03-parcours.yaml:361
budget_tokens: 500
derniere_verif: 2026-10-24
---

## Déclencheur
Tap sur une autre étape que la courante, sur la carte ou dans la liste du panneau (DEC-40, DEC-123).

## Déroulé
1. L’étape quittée sans être lue reste non complétée : aucune entrée « visitée » n’est écrite (DEC-09).
2. L’étape touchée devient courante ; la progression et le slider se mettent à jour.
3. Aucune confirmation, aucun message de reproche.

## Bifurcations
- Étape touchée = dernière étape : elle devient courante, le parcours ne se termine pas.

## Sorties
Retour à FLX-C5.

## Cas particuliers
- Revenir à une étape déjà vue n’est pas un saut : reconsultation sans changer la progression.
- Rouvrir ensuite une étape sautée la rend vue.
- Pas de sélecteur multi-cibles ni de résumé d’impact (DEC-40).

## Invariants
Aucun.
