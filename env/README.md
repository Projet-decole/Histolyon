Configuration d'environnement (`local.json`, `dev.json` committés ; `demo.json` jamais versionné, AD-16/NFR8) — peuplé à partir des Epics 3 et 10.

- `MODEL_3D_URL` pointe vers un fichier `.glb` : un asset embarqué (`assets/…`, déclaré dans `apps/mobile/pubspec.yaml`, la voie du MVP hors ligne), une URL HTTPS ou un serveur local (`10.0.2.2` ne répond que depuis l'émulateur Android).
- `MODEL_3D_SOURCE_URL`, `MODEL_3D_TITLE` et `MODEL_3D_ATTRIBUTION` renseignent la source, le titre et le crédit affichés par la visionneuse.
- `MODEL_3D_SCALE` est facultatif et sert uniquement aux GLB dont l'échelle doit être corrigée.

Le modèle local Institut Lumière est crédité à Archéomatique sous licence CC BY-NC 4.0, qui n'autorise pas les usages commerciaux.
