# Installer l'APK de démo sur un téléphone Android

Cette recette construit le fichier APK de la démo et l'installe sur un téléphone Android. Une fois installée, l'app fonctionne sans réseau : son contenu est embarqué (DEC-04).

## 1. Construire l'APK

Prérequis sur la machine :

- Flutter **3.47.4** (version de `.fvmrc`) et le SDK Android, licences acceptées (`flutter doctor --android-licenses`).
- `flutter doctor` ne signale aucune erreur sur la ligne « Android toolchain ».

Depuis la racine du dépôt :

```sh
dart run melos run apk
```

La commande enchaîne deux étapes :

1. elle régénère le contenu embarqué (`tools/gen_contenu_embarque.dart`) à partir de `content/` ;
2. elle construit l'APK de release (`flutter build apk --release`), avec la configuration de `env/local.json`.

Le fichier produit est :

```
apps/mobile/build/app/outputs/flutter-apk/app-release.apk
```

Il contient tout ce que l'app a dans ses ressources au moment du build : le contenu, et les tuiles et le modèle 3D quand ils seront embarqués (voir « Ce que l'APK contient »).

## 2. L'installer sur le téléphone

Deux façons de faire, au choix.

**Par câble USB, avec `adb`** (débogage USB activé dans les options pour les développeurs du téléphone) :

```sh
adb install -r apps/mobile/build/app/outputs/flutter-apk/app-release.apk
```

`-r` remplace une version déjà installée.

**Sans outil, en copiant le fichier** :

1. Copier `app-release.apk` sur le téléphone (câble USB en mode « transfert de fichiers », Google Drive, mail…).
2. Ouvrir le fichier depuis l'app « Fichiers » du téléphone.
3. Android demande d'autoriser l'installation d'apps depuis cette source (« sources inconnues ») : accepter pour cette app seulement.
4. Confirmer l'installation, puis ouvrir **HistoLyon** depuis l'écran d'accueil.

## 3. Vérifier la démo hors ligne

1. Lancer l'app une première fois.
2. Passer le téléphone en mode avion, fermer l'app (la retirer des apps récentes), la relancer.
3. L'app démarre et affiche son contenu, sans message d'erreur réseau.

## Bon à savoir

- **Signature** : l'APK est signé avec la clé de débogage de la machine qui l'a construit (pas de signature de publication, hors périmètre de #136). Un APK construit sur une autre machine ne peut pas remplacer l'app déjà installée : Android refuse la mise à jour (« conflit de signature »). Il faut alors désinstaller l'app, puis installer le nouvel APK. La désinstallation efface le profil local (favoris, historique).
- **Taille** : l'APK contient les bibliothèques natives des trois architectures (arm64, arm, x86_64), pour s'installer sur n'importe quel téléphone. C'est plus lourd, mais il n'y a qu'un fichier à transmettre.
- **Permission réseau** : le manifeste déclare `INTERNET`. La démo n'en a pas besoin ; elle sert aux ressources distantes (Supabase au second semestre, visionneuse 3D si elle charge un modèle en ligne). Aucune demande de permission ne s'affiche à l'installation.

## Ce que l'APK contient

| Élément | Où | Embarqué par `melos run apk` |
| --- | --- | --- |
| Contenu (époques, pins, parcours) | `apps/mobile/assets/contenu/contenu.json` | Oui, régénéré à chaque build |
| Tuiles de la carte (`lyon.pmtiles`) | ressources de `apps/mobile`, hors git | Pas encore : l'extraction arrive avec #131, qui ajoutera son étape à la commande `apk` |
| Modèle 3D | — | Aucun fichier de modèle n'existe à ce jour |

Une étape ajoutée à la démo (tuiles, modèle 3D, audio) s'ajoute à la commande `apk` de `pubspec.yaml`, pour qu'une seule commande produise toujours un APK complet.
