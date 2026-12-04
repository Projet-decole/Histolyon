import 'dart:math' as math;
import 'dart:ui' show Size;

import 'package:maplibre/maplibre.dart' show Geographic, LngLatBounds;

/// Cadrage de la carte de Lyon (CAP-D1.1) : centrage, zoom de départ et
/// bornes qui gardent l'écran entier dans l'emprise des tuiles (CF3).
///
/// MapLibre Native (Android) ne borne que le **centre** de la carte
/// (`latLngBoundsForCameraTarget`) : avec l'emprise brute, un centre posé au
/// bord laisse voir une demi-largeur d'écran sans tuiles (les bords gris de
/// DEC-110). On borne donc le centre à l'emprise réduite d'une demi-vue, ce
/// qui dépend du zoom, et on interdit les zooms où l'emprise ne couvre plus
/// l'écran.

/// Bellecour, centrage initial systématique (DEC-21, CAP-D1.1 R2).
const bellecour = Geographic(lon: 4.8320, lat: 45.7578);

/// Emprise du fichier de tuiles embarqué (DEC-06). Provisoire : c'est celle
/// du spike (DEC-110), à confirmer (QO-802) ; elle doit rester identique à
/// `empriseLyon` de `tools/tuiles.dart` (vérifié par un test).
const empriseTuiles = LngLatBounds(
  longitudeWest: 4.77,
  longitudeEast: 4.93,
  latitudeSouth: 45.70,
  latitudeNorth: 45.80,
);

/// Centre géographique de [empriseTuiles] (en projection : voir [_versGeo]).
final Geographic centreEmprise = _versGeo(
  (_x(empriseTuiles.longitudeWest) + _x(empriseTuiles.longitudeEast)) / 2,
  (_y(empriseTuiles.latitudeNorth) + _y(empriseTuiles.latitudeSouth)) / 2,
);

/// Zoom d'ouverture, celui du spike (DEC-110). Provisoire (QO-803).
const zoomInitial = 13.0;

/// Zoom maximal de la carte : l'échelle de la rue. Les pins n'y sont plus
/// regroupés (DEC-114).
const zoomMax = 18.0;

/// MapLibre dessine le monde en tuiles de 512 points logiques.
const _tailleTuile = 512.0;

/// Le plus petit zoom où l'emprise couvre tout l'écran [ecran] (points
/// logiques) : en dessous, on verrait du vide autour de Lyon.
double zoomCouvrant(Size ecran) {
  final largeur =
      _x(empriseTuiles.longitudeEast) - _x(empriseTuiles.longitudeWest);
  final hauteur =
      _y(empriseTuiles.latitudeSouth) - _y(empriseTuiles.latitudeNorth);
  return math.max(
    _log2(ecran.width / (_tailleTuile * largeur)),
    _log2(ecran.height / (_tailleTuile * hauteur)),
  );
}

/// Zoom d'ouverture : [zoomInitial], sauf si l'écran est si grand qu'il
/// faut zoomer davantage pour ne pas voir de vide.
double zoomDeDepart(Size ecran) => math.max(zoomInitial, zoomCouvrant(ecran));

/// Bornes du centre de la carte au [zoom] donné : l'emprise réduite d'une
/// demi-vue de chaque côté, pour que l'écran [ecran] reste dans l'emprise.
/// Sous le zoom couvrant, elles se réduisent au centre de l'emprise.
LngLatBounds bornesDuCentre(Size ecran, double zoom) {
  final monde = _tailleTuile * math.pow(2, zoom);
  final demiL = ecran.width / 2 / monde;
  final demiH = ecran.height / 2 / monde;
  final (ouest, est) = _resserrer(
    _x(empriseTuiles.longitudeWest) + demiL,
    _x(empriseTuiles.longitudeEast) - demiL,
  );
  final (nord, sud) = _resserrer(
    _y(empriseTuiles.latitudeNorth) + demiH,
    _y(empriseTuiles.latitudeSouth) - demiH,
  );
  final nordOuest = _versGeo(ouest, nord);
  final sudEst = _versGeo(est, sud);
  return LngLatBounds(
    longitudeWest: nordOuest.lon,
    longitudeEast: sudEst.lon,
    latitudeSouth: sudEst.lat,
    latitudeNorth: nordOuest.lat,
  );
}

/// [point] ramené dans [bornes] (inchangé s'il y est déjà).
Geographic contraindre(Geographic point, LngLatBounds bornes) => Geographic(
  lon: point.lon.clamp(bornes.longitudeWest, bornes.longitudeEast),
  lat: point.lat.clamp(bornes.latitudeSouth, bornes.latitudeNorth),
);

/// Un intervalle vide (vue plus grande que l'emprise) devient son milieu.
(double, double) _resserrer(double debut, double fin) {
  if (debut <= fin) return (debut, fin);
  final milieu = (debut + fin) / 2;
  return (milieu, milieu);
}

// Projection Web Mercator, en fractions du monde : x de 0 (antiméridien
// ouest) à 1, y de 0 (nord) à 1 (sud).
double _x(double lon) => (lon + 180) / 360;

double _y(double lat) {
  final phi = lat * math.pi / 180;
  return (1 - math.log(math.tan(math.pi / 4 + phi / 2)) / math.pi) / 2;
}

Geographic _versGeo(double x, double y) {
  final n = math.pi * (1 - 2 * y);
  final lat = math.atan((math.exp(n) - math.exp(-n)) / 2) * 180 / math.pi;
  return Geographic(lon: x * 360 - 180, lat: lat);
}

double _log2(double v) => math.log(v) / math.ln2;
