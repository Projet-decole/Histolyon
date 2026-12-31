import 'dart:math' as math;

/// Un lieu ou un point de chemin, en degrés.
typedef PointTrace = ({double lat, double lon});

/// Projection Web Mercator, celle de la carte, en fractions du monde : x de 0
/// (antiméridien ouest) à 1, y de 0 (nord) à 1 (sud).
double xMercator(double lon) => (lon + 180) / 360;

double yMercator(double lat) {
  final phi = lat * math.pi / 180;
  return (1 - math.log(math.tan(math.pi / 4 + phi / 2)) / math.pi) / 2;
}
