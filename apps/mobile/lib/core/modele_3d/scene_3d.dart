import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'adresse_modele.dart';
import 'pilote_scene_3d.dart';
import 'scene_web_autre.dart' if (dart.library.js_interop) 'scene_web.dart';

part 'scene_3d.g.dart';

/// Vue de départ : de biais, un peu en hauteur, à la distance qui fait
/// tenir tout le modèle (`auto`).
const _cameraDepart = '30deg 70deg auto';
const _cameraProche = 'auto 0deg 0.05m';
const _cameraHaute = 'auto 90deg auto';
const _sensibiliteCamera = '0.5';

/// Rotation lente au repos, qui montre que le modèle se manipule.
const _rotationRepos = '10deg';

/// Délai avant que la rotation au repos reprenne après un geste.
const _repriseRotation = Duration(seconds: 3);

/// Construit le rendu d'une [Scene3d]. Les tests le remplacent : la vue web
/// du moteur 3D n'existe pas hors d'un appareil.
typedef ConstructeurScene3d = Widget Function(
  BuildContext context,
  Scene3d scene,
);

@riverpod
ConstructeurScene3d constructeurScene3d(Ref ref) => _sceneModelViewer;

/// Pilote la caméra d'une [Scene3d] depuis Flutter, quand la visionneuse ne
/// reçoit pas elle-même les gestes (le modèle dans le carré de la fiche,
/// au milieu d'une page qui défile, DEC-117).
class ControleScene3d {
  PiloteScene3d? _pilote;

  /// Rotation horizontale demandée depuis la création, en radians.
  double get rotation => _rotation;
  double _rotation = 0;

  /// Fait tourner le modèle de [radians] autour de son axe vertical, sous le
  /// doigt, sans lissage.
  void tourner(double radians) {
    _rotation += radians;
    _pilote?.tourner(radians);
  }

  /// Fin du geste : le modèle glisse encore un peu sur sa lancée
  /// ([vitesse] en radians par seconde), puis la rotation au repos reprend.
  void relacher(double vitesse) {
    final elan = vitesse * 0.25;
    _rotation += elan;
    _pilote?.relacher(elan, _repriseRotation);
  }
}

/// La caméra pilotée dans la vue web de `model_viewer_plus` (Android).
class _PiloteVueWeb implements PiloteScene3d {
  _PiloteVueWeb(this._vue);

  final WebViewController _vue;

  @override
  void tourner(double radians) => _executer('''
      v.autoRotate = false;
      const o = v.getCameraOrbit();
      v.cameraOrbit = (o.theta - $radians) + 'rad ' + o.phi + 'rad ' + o.radius + 'm';
      v.jumpCameraToGoal();
    ''');

  @override
  void relacher(double radians, Duration reprise) => _executer('''
      const o = v.getCameraOrbit();
      v.cameraOrbit = (o.theta - $radians) + 'rad ' + o.phi + 'rad ' + o.radius + 'm';
      clearTimeout(window.reprise);
      window.reprise = setTimeout(() => { v.autoRotate = true; }, ${reprise.inMilliseconds});
    ''');

  void _executer(String corps) => _vue.runJavaScript(
    "(() => { const v = document.querySelector('model-viewer'); "
    'if (!v) return; $corps })();',
  );
}

/// Un modèle 3D rendu par `<model-viewer>`, partagé par la vignette de la
/// fiche d'un pin et la visionneuse plein écran (DEC-117).
///
/// Le moteur ne relit pas ses réglages après sa création : la scène est
/// toujours manipulable, sur fond transparent ; c'est la surface qui la
/// porte qui décide si elle reçoit les gestes, et qui peint le fond.
class Scene3d extends ConsumerWidget {
  Scene3d({
    super.key,
    required this.modele,
    required this.description,
    ControleScene3d? controle,
    this.echelle,
    this.onCharge,
    this.onErreur,
  }) : controle = controle ?? ControleScene3d();

  final Uri modele;

  /// Texte alternatif du modèle (son titre).
  final String description;
  final ControleScene3d controle;
  final String? echelle;
  final VoidCallback? onCharge;
  final VoidCallback? onErreur;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(constructeurScene3dProvider)(context, this);
}

Widget _sceneModelViewer(BuildContext context, Scene3d scene) =>
    _SceneModelViewer(scene: scene);

/// Numéro des visionneuses créées : chacune a son identifiant dans la page.
var _visionneuses = 0;

class _SceneModelViewer extends StatefulWidget {
  const _SceneModelViewer({required this.scene});

  final Scene3d scene;

  @override
  State<_SceneModelViewer> createState() => _SceneModelViewerState();
}

class _SceneModelViewerState extends State<_SceneModelViewer> {
  final _id = 'scene-3d-${_visionneuses++}';
  void Function()? _arreterRecherche;

  @override
  void initState() {
    super.initState();
    // Sur le web, le script de la visionneuse n'est pas exécuté : l'app
    // écoute elle-même l'élément de la page (#229).
    if (kIsWeb) {
      _arreterRecherche = brancherSceneWeb(
        _id,
        reprise: _repriseRotation,
        sensibilite: _sensibiliteCamera,
        onCharge: () {
          if (mounted) widget.scene.onCharge?.call();
        },
        onErreur: () {
          if (mounted) widget.scene.onErreur?.call();
        },
        onPilote: (pilote) => widget.scene.controle._pilote = pilote,
      );
    }
  }

  @override
  void dispose() {
    _arreterRecherche?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scene = widget.scene;
    final reduit = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return ModelViewer(
      id: _id,
      src: adresseModele(scene.modele, web: kIsWeb, page: Uri.base).toString(),
      alt: scene.description,
      ar: false,
      backgroundColor: Colors.transparent,
      cameraControls: true,
      interactionPrompt: InteractionPrompt.none,
      // Rotation lente au repos, arrêtée dès qu'on touche le modèle. Coupée
      // en mouvement réduit.
      autoRotate: !reduit,
      autoRotateDelay: 0,
      rotationPerSecond: _rotationRepos,
      loading: Loading.eager,
      scale: scene.echelle,
      cameraOrbit: _cameraDepart,
      minCameraOrbit: _cameraProche,
      maxCameraOrbit: _cameraHaute,
      // Sur le web, le paquet écrit sinon toute la page de la visionneuse
      // dans la console.
      debugLogging: false,
      onWebViewCreated: (vue) => scene.controle._pilote = _PiloteVueWeb(vue),
      // La barre de progression du moteur est remplacée par l'état de l'app.
      relatedCss:
          'model-viewer { --progress-bar-height: 0px; '
          '--poster-color: transparent; background-color: transparent; }',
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
      // Android seulement : sur le web, ce script n'est pas exécuté.
      relatedJs:
          """
        const viewer = document.querySelector('model-viewer');
        viewer.setAttribute('orbit-sensitivity', '$_sensibiliteCamera');
        // Elle tourne dès l'ouverture, puis reprend 3 s après chaque geste.
        viewer.addEventListener('load', () => {
          viewer.autoRotateDelay = ${_repriseRotation.inMilliseconds};
        });
        const signaler = (m) => {
          if (typeof HistoLyon !== 'undefined') HistoLyon.postMessage(m);
        };
        viewer.addEventListener('load', () => signaler('charge'));
        viewer.addEventListener('error', () => signaler('erreur'));
        if (viewer.loaded) signaler('charge');
      """,
    );
  }
}
