---
id: FLX-A3
type: flux
titre: "Navigation sur la carte et sélection d’époque"
statut: mvp
priorite: coeur
jalon: JAL-FU2
liens:
  ecrans: [ECR-CARTE-PRINCIPALE, ECR-CARTE-APERCU-PIN]
  invariants: [INV-07, INV-09]
  decisions: [DEC-02, DEC-07, DEC-08, DEC-112]
anciens_ids: [A3]
sources:
  - conception/06-flows/01-decouverte.yaml:141
budget_tokens: 500
derniere_verif: 2026-12-02
---

## Déclencheur
La personne déplace ou zoome la carte, ou fait glisser le slider d’époques.

## Déroulé
1. Déplacement ou zoom : la carte se recadre dans l’emprise ; les pins visibles suivent la plage sélectionnée.
2. Glissement d’une poignée du slider (CAP-D1.2) : la plage courante est lisible ; si la période de la plage change, l’apparence de la carte et le titre de période changent en fondu (CAP-D1.3).
3. Relâche : la poignée se cale sur l’époque la plus proche du catalogue (INV-07, TOK-CHO-CALAGE-EPOQUE) ; les pins des époques de la plage se chargent, pas pendant le geste.
4. Sur la frise entière (au lancement, DEC-112), tous les pins de toutes les époques sont visibles.

## Bifurcations
- Tap sur un pin → ECR-CARTE-APERCU-PIN ; fermeture → retour à la carte.
- Parcours actif : la plage se place sur l’époque de l’étape ; un geste manuel prime sans casser le parcours (DEC-07).

## Sorties
Carte recadrée ou époque mise à jour ; exploration continue.

## Cas particuliers
- Aucun pin dans la plage : message d’invitation (ECR-CARTE-PRINCIPALE).
- Un pin sans position n’est pas affiché sur la carte (INV-09).
- Sans réseau : sans effet (DEC-04).

## Invariants
INV-07, INV-09.
