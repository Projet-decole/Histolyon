---
id: ECR-PIN-CONSULTATION-APPROFONDIE
type: ecran
titre: "Consultation approfondie d’un pin"
statut: mvp
priorite: coeur
jalon: JAL-FU3
liens:
  capacites: [CAP-D2.5, CAP-D2.6, CAP-D2.2, CAP-D8.1]
  flux: [FLX-B2, FLX-B4]
  composants: [COMP-LAYOUT-CONSULTATION-PIN-APPROFONDIE, COMP-HEADER-RETOUR-TITRE, COMP-CHIP-CATEGORIE, COMP-CHIP-EPOQUE, COMP-ZONE-NARRATION, COMP-SAVIEZ-VOUS, COMP-CITATION, COMP-ZONE-SOURCES, COMP-BUTTON-SECONDARY, COMP-MESSAGE-EPHEMERE]
  entites: [ENT-PIN, ENT-CATEGORIE, ENT-EPOQUE, ENT-SOURCE, ENT-MEDIA]
  decisions: [DEC-03, DEC-04, DEC-32, DEC-34, DEC-121, DEC-124]
anciens_ids: [E-PIN-CONSULTATION-APPROFONDIE]
sources:
  - conception/07-ecrans/pin/01-consultation-approfondie.yaml:14
  - conception/08-contenu/04-microcopy-grand-public.yaml:360
images:
  - {etat: nominal, fichier: img/ECR-PIN-CONSULTATION-APPROFONDIE--nominal@2x.png, node_figma: ""}
budget_tokens: 2000
derniere_verif: 2026-10-24
---

## Rôle
Surface de lecture pleine page d’un pin : le récit, ses encarts et ses sources. C’est ici que l’historicité devient visible. Point d’accès à la vue 3D (ECR-PIN-CONSULTATION-3D, décrite par CAP-D8.1).

## Composition
De haut en bas, en un seul défilement :
1. **En-tête** : carte du lieu vu de près (la place d’une future photo), retour posé dessus, titre du pin, puis une ligne : icône de catégorie, catégorie, époque (DEC-124).
2. **Récit principal** (`COMP-ZONE-NARRATION`) : image d’ouverture si elle existe, puis le texte.
3. **Encarts** : « Le saviez-vous » (`COMP-SAVIEZ-VOUS`) et citations (`COMP-CITATION`), distincts du récit (CAP-D2.6).
4. **Point d’accès 3D** : « Voir en 3D », présent seulement si le pin a un modèle 3D (CAP-D8.1). Absent sinon, jamais grisé.
5. **Suite du parcours** : une carte avec le numéro et le nom de l’étape suivante et « Continuer la balade », seulement sur une étape du parcours actif (CAP-D3.5, DEC-123).
6. **Pied « Sources »** (`COMP-ZONE-SOURCES`) : liste des sources avec crédit.

## États
- **chargement** — quand : ouverture ; on voit : structure et titre, indicateur « Chargement ».
- **écriture du récit** — quand : ouverture ; on voit : en-tête, récit qui s’écrit, flèche vers le bas en bas de l’écran (DEC-121).
- **nominal** — quand : récit écrit ; on voit : tout ce qui précède.
- **sans modèle 3D** — le point d’accès 3D est absent.
- **sans encart** — le récit enchaîne sur « Sources ».
- **parcours actif** — « Étape n sur Y » en tête, suite du parcours en pied.
- **pin retiré** — message éphémère « Ce pin a été retiré. Retour à la carte. » puis retour.
- **erreur de chargement** — « Erreur de chargement » et bouton « Réessayer » ; le retour reste possible.

## Interactions
- Retour → surface d’origine (aperçu ou carte, FLX-B2).
- « Voir en 3D » → ECR-PIN-CONSULTATION-3D (FLX-B4).
- « Continuer la balade » → la carte, à l’étape suivante (CAP-D3.5).
- Défilement : lecture continue, médias chargés au fil du défilement ; pendant l’écriture, il affiche tout le récit (DEC-121).
- Flèche vers le bas, pendant l’écriture → tout le récit, en fondu (DEC-121).

## Libellés de l’écran
Interface au vouvoiement (DEC-14), récit au tutoiement.
- Titre : titre du pin sans préfixe (« Bellecour », pas « Pin : Bellecour »).
- « Voir en 3D » · « Sources » (pied) · « Continuer la balade », « Terminer la balade ».
- « Ce pin a été retiré. Retour à la carte. »
- « Chargement » · « Erreur de chargement » · « Réessayer ».
- Pas de libellé de section pour le récit : le récit est l’écran.

## Hors MVP
- Mode présentation (« Mode présentation », « Quitter la présentation »).
- Navigation multi-époques (CAP-D2.3).
- Zone post-narrative : « Petite question », « Pour aller plus loin », « À voir aussi » (CAP-D2.7).
- Audio (« Écouter », « Pause »), section commentaires, favori, partage, signalement.
- Marque « Sources en cours de vérification » : règle prévue, sans pin communautaire au MVP.
- Archives, avant/après, puzzle, frise (DEC-03) ; entrées par lien universel ou proximité (DEC-05).
- Onglets « Récit / Sources / Commentaires » de la microcopy d’origine : rejetés (DEC-32).
