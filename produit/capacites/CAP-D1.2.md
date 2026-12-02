---
id: CAP-D1.2
type: capacite
titre: "Slider d’époques"
statut: mvp
priorite: coeur
jalon: JAL-FU2
liens:
  ecrans: [ECR-CARTE-PRINCIPALE]
  flux: [FLX-A1, FLX-A3]
  entites: [ENT-EPOQUE, ENT-PIN]
  invariants: [INV-07]
  composants: []
  decisions: [DEC-02, DEC-07, DEC-21, DEC-111, DEC-112]
  questions: [QO-102]
anciens_ids: [D1.2]
sources:
  - conception/03-fonctionnalites/01-carte-exploration-temporelle.yaml:153
  - conception/11-reponse-parametrique/03-chorégraphies.yaml:340
  - conception/11-reponse-parametrique/03-chorégraphies.yaml:369
  - conception/04-donnees/00-index.yaml:213
  - content/epoques/antiquite.yaml:1
  - content/periodes/antiquite.yaml:1
budget_tokens: 2500
derniere_verif: 2026-12-02
---

## Intention
Naviguer dans le temps d’un geste continu, sans liste d’options. C’est le geste signature : il transforme la carte moderne en livre vivant. On choisit une plage de temps, « de tant à tant », et le niveau de détail suit la sélection (DEC-112).

## Persona (litmus)
Kenji comprend le mécanisme sans tutoriel ni texte ; Mme Martin défile entre trois époques en classe sans rupture visible, ou montre tout le Moyen Âge d’un coup.

## Version MVP / reporté
- MVP : une plage d’époques choisie avec deux poignées, sur les 11 époques de `content/epoques/*.yaml` regroupées en 6 périodes (`content/periodes/*.yaml`, DEC-112) ; un pin appartient à une seule époque (DEC-02).
- Reporté (S2) : alternative non gestuelle pour les déficiences motrices (QO-102) ; pins multi-époques (CAP-D2.3).

## Règles
R1. Deux poignées, « depuis » et « jusqu’à », délimitent une plage d’époques contiguës ; « depuis » ne dépasse jamais « jusqu’à ».
R2. Sur la même époque, les deux poignées se superposent et n’en font plus qu’une.
R3. À la relâche, la poignée déplacée se cale sur l’époque la plus proche (TOK-CHO-CALAGE-EPOQUE).
R4. Chaque époque occupe la même largeur sur la frise, quelle que soit sa durée en années.
R5. La plage est lisible pendant le geste : sous chaque poignée, la date et l’époque de son bord ; un seul bloc quand les poignées sont superposées ou trop proches.
R6. Si la plage tient dans une période, son nom s’affiche en titre en haut à gauche du slider ; sinon le titre s’estompe (TOK-DUR-STANDARD) et la carte prend l’apparence de base (CAP-D1.3).
R7. La carte montre les pins de toutes les époques de la plage. Ils se rechargent en fondu à la fin du geste, jamais pendant.
R8. L’échantillonnage du geste est celui de TOK-TMP-THROTTLE-DRAG-SLIDER. Aucun repli à fréquence réduite n’est prévu au MVP.
R9. Époques et périodes viennent du catalogue de `content/`, pas du code de l’écran (INV-07).
R10. Au lancement, la plage couvre toute la frise : carte neutre, sans titre, tous les pins (DEC-112).
R11. Un parcours actif place la plage sur l’époque de l’étape courante à chaque changement d’étape (TOK-CHO-PILOTAGE-AUTOMATIQUE-EPOQUE, DEC-07). Un geste sur le slider prime et arrête ce pilotage, sans interrompre le parcours.
R12. Au repos, la frise visible cadre la plage avec une époque de marge de chaque côté ; recadrage en douceur à la relâche (TOK-DUR-LONG). Plus de 6 époques visibles : noms des périodes, sinon des époques.
R13. Pendant le geste, une poignée au bord de la frise visible s’y arrête et la frise s’élargit de ce côté (jusqu’à 4 époques/s), l’autre bord fixe ; ramenée dans sa moitié centrale, elle la resserre jusqu’au cadrage de R12.
R14. Au premier lancement, une indication « Glissez pour traverser les époques. » désigne le slider (FLX-A1) ; elle disparaît au premier geste.

## États et cas limites
- **Repos** : une plage est calée, ses pins sont affichés.
- **Glissement** : une poignée suit le doigt, la plage affichée évolue, aucun pin ne se recharge.
- **Poignées superposées** : une seule poignée visible ; un glissement vers la droite déplace « jusqu’à », vers la gauche « depuis ».
- **Pilotage par parcours** : la plage se déplace seule ; sans retour haptique.
- **Plage sans pin** (la Préhistoire, pour l’instant) : message d’invitation (ECR-CARTE-PRINCIPALE).

## Critères de fin
CF1. Deux poignées délimitent une plage ; amenées sur la même époque, elles n’en font plus qu’une.
CF2. À la relâche, la poignée se cale sur une époque ; les pins des époques de la plage (et seulement les leurs) sont affichés.
CF3. Au lancement, la plage couvre toute la frise et tous les pins sont visibles.
CF4. Aucun pin ne se recharge pendant le geste.
CF5. Le titre de période apparaît quand la plage tient dans une période, et s’estompe sinon.
CF6. Un parcours actif place la plage sur l’époque de l’étape ; un geste manuel ensuite l’emporte sans casser le parcours.
CF7. L’ordre et les libellés des époques et des périodes viennent du catalogue.

## Hors MVP
- Alternative accessible au geste continu : QO-102.
- Pins multi-époques (CAP-D2.3, DEC-02).
- Filtre époque de la recherche (CAP-D1.4).

## Questions ouvertes
QO-102 — alternative non gestuelle au slider continu (déficience motrice) : forme à définir.
