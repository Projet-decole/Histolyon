import 'dart:math' as math;
import 'dart:ui' show Size;

import 'package:flutter/painting.dart' show EdgeInsets;

import 'package:maplibre/maplibre.dart' show Geographic, LngLatBounds;

import '../../../core/trace/projection.dart';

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

/// Centre géographique de [empriseTuiles] (en projection : voir [versGeo]).
final Geographic centreEmprise = versGeo(
  (xMercator(empriseTuiles.longitudeWest) +
          xMercator(empriseTuiles.longitudeEast)) /
      2,
  (yMercator(empriseTuiles.latitudeNorth) +
          yMercator(empriseTuiles.latitudeSouth)) /
      2,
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
      xMercator(empriseTuiles.longitudeEast) -
      xMercator(empriseTuiles.longitudeWest);
  final hauteur =
      yMercator(empriseTuiles.latitudeSouth) -
      yMercator(empriseTuiles.latitudeNorth);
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
    xMercator(empriseTuiles.longitudeWest) + demiL,
    xMercator(empriseTuiles.longitudeEast) - demiL,
  );
  final (nord, sud) = _resserrer(
    yMercator(empriseTuiles.latitudeNorth) + demiH,
    yMercator(empriseTuiles.latitudeSouth) - demiH,
  );
  final nordOuest = versGeo(ouest, nord);
  final sudEst = versGeo(est, sud);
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

/// Zoom le plus fort d'un recadrage : on garde le quartier autour.
const zoomRecadrageMax = 16.0;

/// La vue qui montre tous les [points] dans l'écran, hors des [marges]
/// (panneau du bas, barre d'état), sans sortir de l'emprise.
({Geographic centre, double zoom}) cadrerSur(
  List<PointTrace> points,
  Size ecran,
  EdgeInsets marges,
) {
  final xs = [for (final p in points) xMercator(p.lon)];
  final ys = [for (final p in points) yMercator(p.lat)];
  final (ouest, est) = (xs.reduce(math.min), xs.reduce(math.max));
  final (nord, sud) = (ys.reduce(math.min), ys.reduce(math.max));
  // Au moins un point logique de libre : des marges trop grandes donnent la
  // vue la plus large, pas un calcul impossible.
  final libreL = math.max(ecran.width - marges.horizontal, 1);
  final libreH = math.max(ecran.height - marges.vertical, 1);
  double zoomPour(double libre, double etendue) =>
      etendue <= 0 ? zoomRecadrageMax : _log2(libre / (_tailleTuile * etendue));
  final zoom = math.max(
    math.min(
      math.min(
        zoomPour(libreL.toDouble(), est - ouest),
        zoomPour(libreH.toDouble(), sud - nord),
      ),
      zoomRecadrageMax,
    ),
    zoomCouvrant(ecran),
  );
  // Le milieu des points va au milieu de la zone libre, pas de l'écran.
  final monde = _tailleTuile * math.pow(2, zoom);
  final centre = versGeo(
    (ouest + est) / 2 + (marges.right - marges.left) / 2 / monde,
    (nord + sud) / 2 + (marges.bottom - marges.top) / 2 / monde,
  );
  return (centre: contraindre(centre, bornesDuCentre(ecran, zoom)), zoom: zoom);
}

/// La vue à la part [t] (0 à 1) du chemin entre deux vues : le centre glisse
/// en ligne droite à l'écran, le zoom change d'un pas régulier.
({Geographic centre, double zoom}) vueEntre(
  ({Geographic centre, double zoom}) a,
  ({Geographic centre, double zoom}) b,
  double t,
) {
  if (t >= 1) return b;
  final zoom = a.zoom + (b.zoom - a.zoom) * t;
  // Le centre avance selon l'échelle du moment : sans cela, un zoom avant
  // partirait d'abord de côté.
  final part = (a.zoom - b.zoom).abs() < 1e-6
      ? t
      : (1 - math.pow(2, a.zoom - zoom)) / (1 - math.pow(2, a.zoom - b.zoom));
  final (xa, ya) = (xMercator(a.centre.lon), yMercator(a.centre.lat));
  final (xb, yb) = (xMercator(b.centre.lon), yMercator(b.centre.lat));
  return (
    centre: versGeo(xa + (xb - xa) * part, ya + (yb - ya) * part),
    zoom: zoom,
  );
}

/// Un intervalle vide (vue plus grande que l'emprise) devient son milieu.
(double, double) _resserrer(double debut, double fin) {
  if (debut <= fin) return (debut, fin);
  final milieu = (debut + fin) / 2;
  return (milieu, milieu);
}

/// Un point en fractions du monde (voir [xMercator]), en degrés.
Geographic versGeo(double x, double y) {
  final n = math.pi * (1 - 2 * y);
  final lat = math.atan((math.exp(n) - math.exp(-n)) / 2) * 180 / math.pi;
  return Geographic(lon: x * 360 - 180, lat: lat);
}

double _log2(double v) => math.log(v) / math.ln2;
