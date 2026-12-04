import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'scene_3d.g.dart';

/// Vue de départ : de biais, un peu en hauteur, à la distance qui fait
/// tenir tout le modèle (`auto`).
const _cameraDepart = '30deg 70deg auto';
const _cameraProche = 'auto 0deg 0.05m';
const _cameraHaute = 'auto 90deg auto';
const _sensibiliteCamera = '0.5';

/// Rotation au repos : lente en plein écran, plus lente encore en vignette.
const _rotationPleinEcran = '12deg';
const _rotationVignette = '9deg';

/// Construit le rendu d'une [Scene3d]. Les tests le remplacent : la vue web
/// du moteur 3D n'existe pas hors d'un appareil.
typedef ConstructeurScene3d = Widget Function(
  BuildContext context,
  Scene3d scene,
);

@riverpod
ConstructeurScene3d constructeurScene3d(Ref ref) => _sceneModelViewer;

/// Un modèle 3D rendu par `<model-viewer>`, partagé par la vignette de la
/// fiche d'un pin et la visionneuse plein écran (DEC-117).
///
/// [manipulable] à faux : le modèle tourne seul et ne capte aucun geste, la
/// page qui le porte défile normalement.
class Scene3d extends ConsumerWidget {
  const Scene3d({
    super.key,
    required this.modele,
    required this.description,
    this.manipulable = true,
    this.fond = TOK_COLOR_FOND_PRINCIPAL,
    this.echelle,
    this.onCharge,
    this.onErreur,
  });

  final Uri modele;

  /// Texte alternatif du modèle (son titre).
  final String description;
  final bool manipulable;

  /// Couleur derrière le modèle : celle de la surface qui le porte, la vue
  /// web ne laisse pas toujours voir à travers elle.
  final Color fond;
  final String? echelle;
  final VoidCallback? onCharge;
  final VoidCallback? onErreur;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(constructeurScene3dProvider)(context, this);
}

Widget _sceneModelViewer(BuildContext context, Scene3d scene) {
  final reduit = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  final viewer = ModelViewer(
    src: scene.modele.toString(),
    alt: scene.description,
    ar: false,
    backgroundColor: scene.fond,
    cameraControls: scene.manipulable,
    disablePan: !scene.manipulable,
    disableZoom: !scene.manipulable,
    interactionPrompt: InteractionPrompt.none,
    // Rotation lente au repos, arrêtée dès qu'on touche le modèle : elle
    // montre qu'il se manipule. Coupée en mouvement réduit.
    autoRotate: !reduit,
    autoRotateDelay: 0,
    rotationPerSecond: scene.manipulable
        ? _rotationPleinEcran
        : _rotationVignette,
    loading: Loading.eager,
    scale: scene.echelle,
    cameraOrbit: _cameraDepart,
    minCameraOrbit: _cameraProche,
    maxCameraOrbit: _cameraHaute,
    // La barre de progression du moteur est remplacée par l'état de l'app.
    relatedCss:
        'model-viewer { --progress-bar-height: 0px; '
        '--poster-color: transparent; }',
    javascriptChannels: {
      JavascriptChannel(
        'HistoLyon',
        onMessageReceived: (message) => switch (message.message) {
          'charge' => scene.onCharge?.call(),
          'erreur' => scene.onErreur?.call(),
          _ => null,
        },
      ),
    },
    relatedJs:
        """
      const viewer = document.querySelector('model-viewer');
      viewer.setAttribute('orbit-sensitivity', '$_sensibiliteCamera');
      const signaler = (m) => {
        if (typeof HistoLyon !== 'undefined') HistoLyon.postMessage(m);
      };
      viewer.addEventListener('load', () => signaler('charge'));
      viewer.addEventListener('error', () => signaler('erreur'));
      if (viewer.loaded) signaler('charge');
    """,
  );
  // En vignette, le modèle ne prend aucun geste : la fiche défile, le toucher
  // revient au carré qui ouvre la visionneuse.
  return scene.manipulable ? viewer : IgnorePointer(child: viewer);
}
