---
id: FLX-C5
type: flux
titre: "Vivre le parcours (pas à pas manuel)"
statut: mvp
priorite: important
jalon: JAL-FU3
liens:
  ecrans: [ECR-PARCOURS-EN-COURS-TERRAIN, ECR-TRANSVERSES-PARCOURS-PERSISTANT]
  invariants: [INV-09]
  decisions: [DEC-05, DEC-07, DEC-09, DEC-123]
anciens_ids: [C5]
sources:
  - conception/06-flows/03-parcours.yaml:204
budget_tokens: 500
derniere_verif: 2026-10-24
---

## Déclencheur
Parcours lancé (FLX-C4), ou tap sur la surface persistante.

## Déroulé
1. Sur la carte, le panneau montre « Étape n sur Y » et l’étape courante.
2. L’utilisateur ouvre l’étape (FLX-E3) ; la consultation du pin s’ouvre.
3. « Continuer la balade », au pied du récit ou dans le panneau, rend l’étape suivante courante ; la carte et le slider suivent (DEC-07, DEC-123).
4. Il répète jusqu’à la dernière étape.

## Bifurcations
- Tap sur une autre étape, sur la carte ou dans la liste : FLX-C8.
- « Terminer la balade », sur la dernière étape lue : FLX-C9.
- « Arrêter la balade » + confirmation : parcours abandonné, surface persistante retirée.

## Sorties
Fin (FLX-C9) ou abandon.

## Cas particuliers
- Géolocalisation, alerte de proximité, déviation, pause, hors-ligne, audio : hors MVP (DEC-05).

## Invariants
INV-09
