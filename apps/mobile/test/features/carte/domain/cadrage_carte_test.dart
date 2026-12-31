import 'dart:math' as math;
import 'dart:ui' show Size;

import 'package:flutter/painting.dart' show EdgeInsets;
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre/maplibre.dart' show Geographic, LngLatBounds;

import 'package:mobile/features/carte/domain/cadrage_carte.dart';

// Projection Web Mercator, recalculée ici sans passer par le code testé :
// fraction de la largeur (x) et de la hauteur (y, 0 au nord) du monde.
double _x(double lon) => (lon + 180) / 360;
double _y(double lat) {
  final phi = lat * math.pi / 180;
  return (1 - math.log(math.tan(math.pi / 4 + phi / 2)) / math.pi) / 2;
}

/// Taille du monde en points logiques au zoom [z] (tuiles de 512 points).
double _monde(double z) => 512 * math.pow(2, z).toDouble();

/// Ce que l'écran montre, en fractions du monde, autour de [centre].
({double ouest, double est, double nord, double sud}) _vue(
  Geographic centre,
  Size ecran,
  double zoom,
) {
  final demiL = ecran.width / 2 / _monde(zoom);
  final demiH = ecran.height / 2 / _monde(zoom);
  return (
    ouest: _x(centre.lon) - demiL,
    est: _x(centre.lon) + demiL,
    nord: _y(centre.lat) - demiH,
    sud: _y(centre.lat) + demiH,
  );
}

const _eps = 1e-9;

bool _dansEmprise(Geographic centre, Size ecran, double zoom) {
  final v = _vue(centre, ecran, zoom);
  return v.ouest >= _x(empriseTuiles.longitudeWest) - _eps &&
      v.est <= _x(empriseTuiles.longitudeEast) + _eps &&
      v.nord >= _y(empriseTuiles.latitudeNorth) - _eps &&
      v.sud <= _y(empriseTuiles.latitudeSouth) + _eps;
}

List<Geographic> _coins(LngLatBounds b) => [
  Geographic(lon: b.longitudeWest, lat: b.latitudeNorth),
  Geographic(lon: b.longitudeEast, lat: b.latitudeNorth),
  Geographic(lon: b.longitudeWest, lat: b.latitudeSouth),
  Geographic(lon: b.longitudeEast, lat: b.latitudeSouth),
];

// Téléphone compact, téléphone haut, tablette en paysage.
const _ecrans = [Size(360, 640), Size(412, 915), Size(1280, 800)];

void main() {
  test("Bellecour est dans l'emprise des tuiles (DEC-21)", () {
    expect(
      bellecour.lon,
      inInclusiveRange(
        empriseTuiles.longitudeWest,
        empriseTuiles.longitudeEast,
      ),
    );
    expect(
      bellecour.lat,
      inInclusiveRange(
        empriseTuiles.latitudeSouth,
        empriseTuiles.latitudeNorth,
      ),
    );
  });

  group('zoom couvrant', () {
    for (final ecran in _ecrans) {
      test("à ce zoom, l'emprise remplit l'écran $ecran sans bord vide", () {
        final z = zoomCouvrant(ecran);
        final largeur =
            (_x(empriseTuiles.longitudeEast) -
                _x(empriseTuiles.longitudeWest)) *
            _monde(z);
        final hauteur =
            (_y(empriseTuiles.latitudeSouth) -
                _y(empriseTuiles.latitudeNorth)) *
            _monde(z);

        expect(largeur, greaterThanOrEqualTo(ecran.width - 1e-6));
        expect(hauteur, greaterThanOrEqualTo(ecran.height - 1e-6));
        // Au plus juste : une des deux dimensions tient exactement.
        expect(
          math.min(largeur - ecran.width, hauteur - ecran.height),
          closeTo(0, 1e-6),
        );
      });
    }

    test("un demi-niveau plus bas, l'écran déborde de l'emprise", () {
      const ecran = Size(412, 915);
      final z = zoomCouvrant(ecran) - 0.5;
      expect(_dansEmprise(centreEmprise, ecran, z), isFalse);
    });
  });

  group('zoom de départ', () {
    test('sur un téléphone, la carte part du zoom initial', () {
      expect(zoomDeDepart(const Size(412, 915)), zoomInitial);
    });

    test("sur un très grand écran, il monte jusqu'au zoom couvrant", () {
      const ecran = Size(4000, 4000);
      expect(zoomCouvrant(ecran), greaterThan(zoomInitial));
      expect(zoomDeDepart(ecran), zoomCouvrant(ecran));
    });
  });

  group('bornes du centre (CF3 : on ne sort pas de l’emprise)', () {
    for (final ecran in _ecrans) {
      final zc = zoomCouvrant(ecran);
      for (final zoom in [zc, zc + 0.5, zc + 1, 15.0, 18.0]) {
        test('écran $ecran, zoom ${zoom.toStringAsFixed(2)} : '
            "centre sur un coin des bornes, l'écran reste dans l'emprise", () {
          final bornes = bornesDuCentre(ecran, zoom);
          for (final coin in _coins(bornes)) {
            expect(_dansEmprise(coin, ecran, zoom), isTrue, reason: '$coin');
          }
        });
      }
    }

    test("plus on zoome, plus le centre peut s'approcher du bord", () {
      const ecran = Size(412, 915);
      final proche = bornesDuCentre(ecran, 16);
      final loin = bornesDuCentre(ecran, 13);
      expect(proche.longitudeWest, lessThan(loin.longitudeWest));
      expect(proche.latitudeNorth, greaterThan(loin.latitudeNorth));
    });

    test('à tout zoom, les bornes du centre ne sont jamais inversées', () {
      for (final ecran in _ecrans) {
        for (var zoom = 8.0; zoom <= 18; zoom += 0.25) {
          final b = bornesDuCentre(ecran, zoom);
          expect(b.longitudeWest, lessThanOrEqualTo(b.longitudeEast));
          expect(b.latitudeSouth, lessThanOrEqualTo(b.latitudeNorth));
        }
      }
    });

    test("bien sous le zoom couvrant, les bornes se réduisent au centre de l'emprise", () {
      // Trois niveaux plus bas, l'écran déborde l'emprise dans les deux
      // sens : le centre n'a plus de jeu sur aucun axe.
      const ecran = Size(412, 915);
      final bornes = bornesDuCentre(ecran, zoomCouvrant(ecran) - 3);
      for (final coin in _coins(bornes)) {
        expect(coin.lon, closeTo(centreEmprise.lon, 1e-9));
        expect(coin.lat, closeTo(centreEmprise.lat, 1e-9));
      }
    });
  });

  group('contraindre', () {
    const bornes = LngLatBounds(
      longitudeWest: 4.80,
      longitudeEast: 4.86,
      latitudeSouth: 45.74,
      latitudeNorth: 45.78,
    );

    test('un point dans les bornes ne bouge pas', () {
      final p = contraindre(bellecour, bornes);
      expect(p.lon, bellecour.lon);
      expect(p.lat, bellecour.lat);
    });

    test('un point hors des bornes revient sur leur bord', () {
      final p = contraindre(const Geographic(lon: 4.95, lat: 45.60), bornes);
      expect(p.lon, 4.86);
      expect(p.lat, 45.74);
    });
  });

  group('cadrerSur : montrer un parcours', () {
    const points = [
      (lat: 45.7674, lon: 4.8336),
      (lat: 45.7600, lon: 4.8318),
      (lat: 45.7622, lon: 4.8226),
    ];
    const marges = EdgeInsets.fromLTRB(24, 64, 24, 320);

    test('tous les points sont dans la zone libre de chaque écran', () {
      for (final ecran in _ecrans) {
        final vue = cadrerSur(points, ecran, marges);
        final monde = _monde(vue.zoom);
        for (final p in points) {
          final dx = (_x(p.lon) - _x(vue.centre.lon)) * monde + ecran.width / 2;
          final dy =
              (_y(p.lat) - _y(vue.centre.lat)) * monde + ecran.height / 2;
          expect(dx, inInclusiveRange(23.9, ecran.width - 23.9));
          expect(dy, inInclusiveRange(63.9, ecran.height - 319.9));
        }
        expect(_dansEmprise(vue.centre, ecran, vue.zoom), isTrue);
      }
    });

    test('la vue est la plus proche possible', () {
      final vue = cadrerSur(points, const Size(393, 780), marges);
      final monde = _monde(vue.zoom);
      final largeur = (_x(points.first.lon) - _x(points.last.lon)) * monde;
      final hauteur = (_y(points[1].lat) - _y(points.first.lat)) * monde;
      expect(largeur > 344 || hauteur > 395, isTrue);
    });

    test('un seul lieu, ou deux tout proches : pas de zoom extrême', () {
      final vue = cadrerSur([points.first], _ecrans.first, marges);
      expect(vue.zoom, zoomRecadrageMax);
    });

    test('des marges plus grandes que l’écran ne cassent rien', () {
      final vue = cadrerSur(
        points,
        const Size(300, 200),
        const EdgeInsets.all(400),
      );
      expect(vue.zoom.isFinite, isTrue);
    });
  });

  group('vueEntre : glisser d’une vue à l’autre', () {
    const a = (centre: Geographic(lon: 4.83, lat: 45.76), zoom: 13.0);
    const b = (centre: Geographic(lon: 4.84, lat: 45.77), zoom: 16.0);

    test('part de la première, arrive exactement sur la seconde', () {
      expect(vueEntre(a, b, 0).centre.lon, closeTo(4.83, 1e-9));
      expect(vueEntre(a, b, 0).zoom, 13);
      expect(vueEntre(a, b, 1), b);
    });

    test('la destination avance droit vers le milieu, sans détour', () {
      var avant = double.infinity;
      for (var t = 0.0; t <= 1; t += 0.05) {
        final v = vueEntre(a, b, t);
        final ecart =
            (_x(b.centre.lon) - _x(v.centre.lon)).abs() * _monde(v.zoom);
        expect(ecart, lessThanOrEqualTo(avant + 1e-6));
        avant = ecart;
      }
    });

    test('à zoom égal, le centre avance d’un pas régulier', () {
      final v = vueEntre(a, (centre: b.centre, zoom: 13), 0.5);
      expect(v.centre.lon, closeTo(4.835, 1e-9));
    });
  });
}
