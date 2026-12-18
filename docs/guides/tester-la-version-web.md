# Guide — Tester la version web

**Ticket source :** #232. La version web (GitHub Pages) a des défauts que l'APK n'a pas : la carte est un élément HTML sous le canvas de Flutter, la 3D aussi, et Pages compresse les fichiers. Le test d'acceptation Android (`integration_test/app_test.dart`) ne les voit pas. Ce guide décrit les deux outils de `apps/mobile/test_web/`.

| Outil | Ce qu'il vérifie | Navigateur |
| --- | --- | --- |
| `parcours_web.mjs` | Le parcours de la première tranche, étape par étape, avec une capture par étape | Chromium (Playwright) |
| `mesure_fluidite.mjs` | Les images par seconde pendant des gestes (carte, molette, slider, aperçu, fiche) | Firefox installé sur le poste |

Aucun des deux ne tourne en CI (Chromium et WebGL logiciel en CI : à décider à part).

## 1. Installer (une fois)

Il faut Node 22 ou plus. Depuis `apps/mobile/test_web/` :

```bash
npm install
```

```bash
npx playwright install chromium
```

Pour construire la version web, les médias hors git doivent être dans `apps/mobile/` : `assets/carte/lyon.pmtiles` (`dart run tools/tuiles.dart`, voir `tools/README.md`) et `assets/modeles/fontaine-jacobins-2k.glb` (le modèle 3D, hors git comme tout média de contenu). Sans le modèle, les étapes 8 à 10 échouent.

## 2. Rejouer le parcours

```bash
node parcours_web.mjs
```

Sans option, le script sert `apps/mobile/build/web` sous `/Histolyon/` (comme Pages, avec les requêtes Range) et la construit d'abord si elle manque. Options :

| Option | Effet |
| --- | --- |
| `--construire` | Reconstruit la version web avant (`flutter build web --release --base-href /Histolyon/`, quelques minutes) |
| `--comme-pages` | Sert en gzip et ignore les requêtes Range, comme GitHub Pages |
| `--url <adresse>` | Vise une version déjà servie, par exemple `https://projet-decole.github.io/Histolyon/` après une publication |
| `--gpu` | WebGL matériel (Vulkan) au lieu de logiciel ; plus rapide, dépend du poste |

Les étapes, dans l'ordre :

1. la carte s'affiche avec ses pins et le slider ;
2. glisser le slider (aller et retour) ne déplace pas la carte ;
3. toucher le pin du palais de la Bourse ouvre son aperçu ;
4. toucher le texte de l'aperçu ne le ferme pas ;
5. « Voir le récit » déplie l'aperçu en fiche ;
6. la flèche affiche tout le récit ;
7. le retour ramène à la carte ;
8. la vignette 3D de la fontaine des Jacobins se charge (lien direct `#/pin/fontaine-des-jacobins`) ;
9. glisser sur la vignette fait tourner le modèle ;
10. « Voir en 3D » ouvre le plein écran, « Fermer la vue 3D » revient à la fiche.

### Lire le résultat

Chaque étape s'affiche avec ✓ ou ✗ et sa durée ; un ✗ donne la raison (`→ …`). Quand un élément manque, la raison liste les libellés visibles à ce moment, ce qui dit en général où l'app s'est arrêtée. Suivent les incidents relevés (erreurs JavaScript, réponses HTTP 400 ou plus), puis le bilan. Le code de sortie vaut 1 si une étape échoue.

Les captures sont dans `apps/mobile/test_web/captures/` : `NN-ok.png` ou `NN-echec.png`, prises à la fin de chaque étape. Le dossier est vidé à chaque lancement et ignoré par git.

Une étape qui échoue entraîne souvent les suivantes (si l'aperçu se ferme, la fiche ne s'ouvre pas) : corrige la première en échec.

### Comment le script lit l'écran

Flutter dessine dans un canvas : le script lit l'écran par l'arbre d'accessibilité de Flutter (éléments `flt-semantics`), qu'il active au chargement et rend transparent aux clics. Les clics passent toujours par des coordonnées, comme un doigt : c'est ce qui révèle les défauts de superposition entre la carte HTML et Flutter. Il suppose un écran de 430 × 900.

Le bouton « Voir en 3D » n'a pas de nœud d'accessibilité à lui (il est fusionné dans un conteneur) : le script le vise dans le coin bas droit de la vignette. Si un libellé change dans l'app (« Voir le récit », « Fermer la vue 3D », « Afficher tout le récit »…), mets le script à jour.

## 3. Mesurer la fluidité

```bash
node mesure_fluidite.mjs
```

Le script lance le Firefox du poste sans fenêtre (WebDriver BiDi), sert `build/web` (ou `--url <adresse>`), attend le chargement, puis mesure sept gestes. Variables : `DPR` (densité de l'écran, 1 par défaut ; 2 pour un écran « retina »), `L` et `H` (taille de la fenêtre), `FIREFOX` (chemin du binaire), `CHARGEMENT_MS` (attente du chargement, 25 s).

La mesure qui discrimine est celle d'un ordinateur portable à écran haute densité, là où la version web saccadait (#233) ; en taille téléphone, Firefox tient 60 img/s :

```bash
L=1600 H=900 DPR=2 node mesure_fluidite.mjs
```

En grand écran, les gestes sur le slider, l'aperçu et la fiche visent des coordonnées pensées pour 430 de large : seuls « glisser la carte » et « zoomer à la molette » se comparent d'une version à l'autre.

Chaque ligne donne les images par seconde et le 95e centile de l'écart entre deux images. 60 img/s et moins de 20 ms : fluide. Sous 45 img/s, ça se voit. Ferme les autres Firefox lancés sans fenêtre avant de mesurer : ils faussent les chiffres. Les mesures de référence et leur contexte sont dans la décision sur la densité de rendu dans Firefox (`produit/decisions/DEC-122.md`, PR #237).
