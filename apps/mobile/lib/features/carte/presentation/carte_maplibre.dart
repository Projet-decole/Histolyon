import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre/maplibre.dart';

import '../../../core/session/session_providers.dart';
import '../domain/cadrage_carte.dart';
import 'couche_pins.dart';

/// TOK-DUR-STANDARD (MOUVEMENT.md) : retour de la carte dans l'emprise.
const _dureeStandard = Duration(milliseconds: 250);

/// La carte MapLibre de Lyon (CAP-D1.1), dans l'emprise des tuiles.
///
/// Vue native : elle ne s'instancie pas dans un test de widget. La logique de
/// cadrage est dans `domain/cadrage_carte.dart`, testée à part ; ce widget ne
/// fait que l'appliquer.
///
/// Le centre est borné selon le zoom (voir `bornesDuCentre`) : quand un geste
/// s'achève, les bornes suivent le nouveau zoom, et si le centre en sort, la
/// carte revient dans l'emprise, sans message (CAP-D1.1, « Hors emprise »).
/// Rotation et inclinaison sont coupées : le MVP ne demande que déplacement
/// et zoom (CF3), et le calcul des bornes suppose une carte orientée au nord.
class CarteMapLibre extends ConsumerStatefulWidget {
  const CarteMapLibre({super.key, required this.style});

  /// Style MapLibre (JSON) : fond de carte et source des tuiles.
  final String style;

  @override
  ConsumerState<CarteMapLibre> createState() => _CarteMapLibreState();
}

class _CarteMapLibreState extends ConsumerState<CarteMapLibre> {
  MapController? _controleur;
  MapCamera? _camera;

  /// Zoom pour lequel les bornes du centre sont calculées ; `null` avant le
  /// premier geste (zoom de départ).
  double? _zoomDesBornes;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, contraintes) {
      final ecran = contraintes.biggest;
      final depart = zoomDeDepart(ecran);
      final centreDepart = contraindre(
        bellecour,
        bornesDuCentre(ecran, depart),
      );
      return MapLibreMap(
        options: MapOptions(
          initStyle: widget.style,
          initCenter: centreDepart,
          initZoom: depart,
          minZoom: zoomCouvrant(ecran),
          maxZoom: zoomMax,
          maxBounds: bornesDuCentre(ecran, _zoomDesBornes ?? depart),
          gestures: const MapGestures(
            rotate: false,
            pan: true,
            zoom: true,
            pitch: false,
          ),
        ),
        onMapCreated: (controleur) => _controleur = controleur,
        // Les pins de la plage d'époques (CAP-D2.1).
        children: const [CouchePins()],
        onEvent: (evenement) => switch (evenement) {
          MapEventMoveCamera(:final camera) => _camera = camera,
          // Sur le web, MapLibre GL JS ne publie la caméra qu'au premier
          // mouvement : sans elle, la couche de pins reste vide. Un saut sur
          // place, invisible, la publie (DEC-119, #222).
          MapEventStyleLoaded() when kIsWeb => _controleur?.moveCamera(
            center: centreDepart,
            zoom: depart,
          ),
          MapEventCameraIdle() => _recadrer(ecran),
          // Toucher la carte hors d'un pin ferme l'aperçu (CAP-D2.4 R5).
          MapEventClick() =>
            ref.read(pinCourantProvider.notifier).definir(null),
          _ => null,
        },
      );
    },
  );

  void _recadrer(Size ecran) {
    final camera = _camera;
    if (camera == null || !mounted) return;
    if (camera.zoom != _zoomDesBornes) {
      setState(() => _zoomDesBornes = camera.zoom);
    }
    final centre = contraindre(
      camera.center,
      bornesDuCentre(ecran, camera.zoom),
    );
    final horsEmprise =
        (centre.lon - camera.center.lon).abs() > 1e-9 ||
        (centre.lat - camera.center.lat).abs() > 1e-9;
    if (horsEmprise) {
      _controleur?.animateCamera(
        center: centre,
        nativeDuration: _dureeStandard,
      );
    }
  }
}
