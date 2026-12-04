import 'dart:ui' show Size;

import 'package:maplibre/maplibre.dart' show Geographic, LngLatBounds;

// Squelette (#98) : les tests d'abord.
const bellecour = Geographic(lon: 4.8320, lat: 45.7578);
const empriseTuiles = LngLatBounds(
  longitudeWest: 4.77,
  longitudeEast: 4.93,
  latitudeSouth: 45.70,
  latitudeNorth: 45.80,
);
const centreEmprise = Geographic(lon: 4.85, lat: 45.75);
const zoomInitial = 13.0;

double zoomCouvrant(Size ecran) => 0;
double zoomDeDepart(Size ecran) => 0;
LngLatBounds bornesDuCentre(Size ecran, double zoom) => empriseTuiles;
Geographic contraindre(Geographic point, LngLatBounds bornes) => point;
