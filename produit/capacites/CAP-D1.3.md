---
id: CAP-D1.3
type: capacite
titre: "Apparence de la carte par époque"
statut: mvp
priorite: coeur
jalon: JAL-FU2
liens:
  ecrans: [ECR-CARTE-PRINCIPALE]
  flux: [FLX-A3]
  entites: [ENT-EPOQUE]
  invariants: []
  composants: []
  decisions: [DEC-06, DEC-12, DEC-20, DEC-112]
  questions: []
anciens_ids: [D1.3]
sources:
  - conception/03-fonctionnalites/01-carte-exploration-temporelle.yaml:238
  - conception/11-reponse-parametrique/04-mappings-parametriques.yaml:60
budget_tokens: 2500
derniere_verif: 2026-12-02
---

## Intention
Faire sentir le temps qui passe : la carte respire l’époque, elle n’est pas une base statique sur laquelle on filtre des pins. Sans cela, le slider n’est qu’un sélecteur.

## Persona (litmus)
Le père lyonnais distingue l’époque à l’œil sans lire l’année ; Mme Martin montre le voyage temporel à ses élèves en défilant trois époques.

## Version MVP / reporté
- MVP : une apparence par période (DEC-112), obtenue en faisant varier des paramètres sur un style de carte unique (DEC-06, DEC-20). Valeurs : TOK-MAP-SLIDER-VERS-AXES-CARTE.
- Reporté (S2) : cartes d’archives en superposition (CAP-D1.5).

## Règles
R1. Chaque période a une apparence distincte, définie par les ancres de TOK-MAP-SLIDER-VERS-AXES-CARTE. Les époques d’une même période partagent son apparence (DEC-112).
R2. Quand la période de la plage change pendant le geste, l’apparence passe de l’une à l’autre en fondu (TOK-DUR-STANDARD), sans saut net.
R3. Si la plage tient dans une seule période, la carte prend exactement l’apparence de cette période ; si elle déborde sur plusieurs périodes, la carte prend l’apparence de base neutre (DEC-112).
R4. Les pins restent visibles et touchables sous toutes les apparences : la lisibilité des pins prime sur la fidélité d’époque.
R5. L’apparence suit l’époque : la personne ne peut pas la personnaliser.
R6. Il n’y a qu’un seul fichier de tuiles et un seul style ; seules les valeurs paramétriques changent (DEC-06).
R7. L’apparence de base est neutre, sans filtre : c’est celle de la période « XXe et XXIe siècles » et celle d’une plage à cheval sur plusieurs périodes, dont la frise entière ; les autres périodes s’en écartent (TOK-MAP-SLIDER-VERS-AXES-CARTE).
R8. Le contraste entre pins et fond reste suffisant sur toutes les apparences (couleurs : DEC-12).

## États et cas limites
- **Transition** : fondu d’une apparence de période à l’autre quand la période de la plage change.
- **Plage dans une période** : apparence exacte de la période.
- **Plage sur plusieurs périodes** : apparence de base neutre.
- **Valeurs non calibrées** : les ancres sont indicatives tant que le calibrage visuel n’est pas fait (voir TOK-MAP-SLIDER-VERS-AXES-CARTE).

## Critères de fin
CF1. Chacune des 6 périodes a une apparence définie et appliquée.
CF2. Le changement de période se fait en fondu, sans saut net.
CF3. Une plage à cheval sur plusieurs périodes montre l’apparence de base.
CF4. Les pins sont visibles et touchables sur les 6 apparences, y compris la plus chargée.
CF5. Aucun second style de carte n’est embarqué.

## Hors MVP
- Superposition de cartes d’archives et reconstitutions (CAP-D1.5).
- Personnalisation de l’apparence par la personne.

## Questions ouvertes
Aucune.
