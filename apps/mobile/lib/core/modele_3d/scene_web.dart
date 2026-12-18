import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import 'pilote_scene_3d.dart';

/// Délai entre deux recherches de l'élément, et nombre de recherches : la
/// vue de `model_viewer_plus` est créée quelques images après le widget.
const _pas = Duration(milliseconds: 100);
const _recherches = 300;

/// Branche l'app sur l'élément `<model-viewer id="[id]">` de la page (#229).
///
/// Sur le web, `model_viewer_plus` insère la visionneuse par `innerHTML` :
/// son script (`relatedJs`) n'est jamais exécuté, et le canal `HistoLyon`
/// n'existe pas. L'app écoute donc elle-même les événements `load` et
/// `error` de l'élément, et pilote sa caméra par ses propriétés. Renvoie de
/// quoi arrêter la recherche si la scène disparaît avant.
void Function() brancherSceneWeb(
  String id, {
  required Duration reprise,
  required String sensibilite,
  required void Function() onCharge,
  required void Function() onErreur,
  required void Function(PiloteScene3d pilote) onPilote,
}) {
  Timer? minuteur;
  var essais = 0;
  void chercher() {
    final element = web.document.querySelector('model-viewer#$id');
    if (element == null) {
      if (++essais < _recherches) minuteur = Timer(_pas, chercher);
      return;
    }
    final visionneuse = element as JSObject;
    element.setAttribute('orbit-sensitivity', sensibilite);
    void charge() {
      // Elle tourne dès l'ouverture, puis reprend après chaque geste.
      visionneuse['autoRotateDelay'] = reprise.inMilliseconds.toJS;
      onCharge();
    }

    element.addEventListener('load', ((web.Event _) => charge()).toJS);
    element.addEventListener('error', ((web.Event _) => onErreur()).toJS);
    if ((visionneuse['loaded'] as JSBoolean?)?.toDart ?? false) charge();
    onPilote(_PiloteElement(visionneuse));
  }

  chercher();
  return () => minuteur?.cancel();
}

class _PiloteElement implements PiloteScene3d {
  _PiloteElement(this._v);

  final JSObject _v;
  Timer? _reprise;

  void _orbite(double radians) {
    final o = _v.callMethod<JSObject>('getCameraOrbit'.toJS);
    double lire(String cle) => (o[cle] as JSNumber).toDartDouble;
    _v['cameraOrbit'] =
        '${lire('theta') - radians}rad ${lire('phi')}rad ${lire('radius')}m'
            .toJS;
  }

  @override
  void tourner(double radians) {
    _reprise?.cancel();
    _v['autoRotate'] = false.toJS;
    _orbite(radians);
    _v.callMethod<JSAny?>('jumpCameraToGoal'.toJS);
  }

  @override
  void relacher(double radians, Duration reprise) {
    _orbite(radians);
    _reprise?.cancel();
    _reprise = Timer(reprise, () => _v['autoRotate'] = true.toJS);
  }
}
