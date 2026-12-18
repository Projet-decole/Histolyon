import 'pilote_scene_3d.dart';

/// Hors du web, il n'y a pas d'élément `<model-viewer>` dans la page : la
/// scène passe par la vue web de `model_viewer_plus` (voir `scene_3d.dart`).
void Function() brancherSceneWeb(
  String id, {
  required Duration reprise,
  required String sensibilite,
  required void Function() onCharge,
  required void Function() onErreur,
  required void Function(PiloteScene3d pilote) onPilote,
}) => () {};
