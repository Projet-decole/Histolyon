// TOK-CHO-TRAJET-ETAPE (DEC-125) : un seul trajet, en avant comme en arrière.
import 'dart:math' as math;

import 'package:flutter/painting.dart' show EdgeInsets, Offset, Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre/maplibre.dart' show Geographic;

import 'package:mobile/core/trace/projection.dart';
import 'package:mobile/features/carte/domain/trajet_etapes.dart';

const _ecran = Size(393, 873);
const _marges = EdgeInsets.fromLTRB(32, 120, 32, 260);
const _lieux = <PointTrace>[
  (lat: 45.7674, lon: 4.8336),
  (lat: 45.7633, lon: 4.8367),
  (lat: 45.7603, lon: 4.8335),
  (lat: 45.7600, lon: 4.8318),
  (lat: 45.7622, lon: 4.8226),
];
final _segments = [
  for (var i = 1; i < _lieux.length; i++)
    [_lieux[i - 1], (lat: _lieux[i - 1].lat, lon: _lieux[i].lon), _lieux[i]],
];

TrajetEtapes _trajet(double de, int vers) =>
    TrajetEtapes(segments: _segments, de: de, vers: vers, ecran: _ecran);

/// Où [p] tombe à l'écran dans la vue [v].
Offset _aLEcran(({Geographic centre, double zoom}) v, PointTrace p) {
  final monde = 512 * math.pow(2, v.zoom).toDouble();
  return _ecran.center(Offset.zero) +
      Offset(
        (xMercator(p.lon) - xMercator(v.centre.lon)) * monde,
        (yMercator(p.lat) - yMercator(v.centre.lat)) * monde,
      );
}

const _depuis = (centre: Geographic(lon: 4.8336, lat: 45.7655), zoom: 16.0);

/// Tous les trajets possibles, plus deux repris en chemin.
final _tous = [
  for (var a = 0; a < 5; a++)
    for (var b = 0; b < 5; b++)
      if (a != b) (a.toDouble(), b),
  (1.4, 4),
  (2.6, 0),
];

void main() {
  for (final (de, vers) in _tous) {
    group('de $de à $vers', () {
      final trajet = _trajet(de, vers);

      test('part d’où l’on est, arrive exactement sur l’étape', () {
        expect(trajet.positionA(0).avancement, de);
        expect(trajet.positionA(0).part, 0);
        final fin = trajet.positionA(trajet.arrivee);
        expect(fin.avancement, vers.toDouble());
        expect(fin.part, 1);
        expect(trajet.positionA(trajet.duree).avancement, vers.toDouble());
      });

      test('avance sans jamais revenir, dans le bon sens', () {
        final sens = vers > de ? 1 : -1;
        var avant = de;
        for (var t = 0.0; t <= trajet.duree; t += 1 / 60) {
          final a = trajet.positionA(t).avancement;
          expect((a - avant) * sens, greaterThanOrEqualTo(-1e-9));
          avant = a;
        }
      });

      test('n’arrive pas avant le contact', () {
        final p = trajet.positionA(trajet.arrivee - 0.05);
        expect(p.part, lessThan(1));
        expect(p.depuisArrivee, isNull);
      });

      test('ne fait pas attendre : 2,2 s au plus jusqu’au pin', () {
        expect(trajet.arrivee, inInclusiveRange(1.2, 2.2));
      });

      test('la tête du tracé reste dans la zone libre', () {
        // Une fois la carte ralliée depuis la vue de départ.
        for (var t = 0.7; t <= trajet.duree; t += 1 / 30) {
          final vue = trajet.vueA(t, _depuis, _marges);
          final tete = _aLEcran(vue, trajet.teteA(t));
          expect(tete.dx, inInclusiveRange(0, _ecran.width), reason: 't=$t');
          expect(
            tete.dy,
            inInclusiveRange(60, _ecran.height - _marges.bottom),
            reason: 't=$t',
          );
        }
      });

      test('la carte ne saute jamais', () {
        var avant = trajet.vueA(0, _depuis, _marges);
        for (var t = 1 / 60; t <= trajet.duree; t += 1 / 60) {
          final vue = trajet.vueA(t, _depuis, _marges);
          expect((vue.zoom - avant.zoom).abs(), lessThan(0.12), reason: 't=$t');
          avant = vue;
        }
      });

      test('finit sur le pin, au milieu de la zone libre', () {
        final vue = trajet.vueA(trajet.duree, _depuis, _marges);
        final attendue = trajet.vueFinale(_marges);
        expect(vue.zoom, closeTo(attendue.zoom, 1e-6));
        final pin = _aLEcran(vue, _lieux[vers]);
        expect(pin.dx, closeTo(_ecran.width / 2, 1));
        expect(pin.dy, closeTo((120 + _ecran.height - _marges.bottom) / 2, 1));
      });
    });
  }

  test('un mouvement continu, qui accélère jusqu’au pin, sans à-coup', () {
    for (final (de, vers) in _tous) {
      final t = _trajet(de, vers);
      const dt = 1 / 60;
      var vitesse = 0.0;
      for (var i = 0.35; i + dt < t.arrivee; i += dt) {
        final v = (t.positionA(i + dt).part - t.positionA(i).part) / dt;
        // Jamais de ralentissement, jamais de bond.
        expect(v, greaterThanOrEqualTo(vitesse - 1e-9), reason: '$de à $vers');
        if (i > 0.5) expect(v, lessThan(vitesse * 1.15), reason: '$de à $vers');
        vitesse = v;
      }
    }
  });

  test('la carte glisse sans coup de fouet et se pose en douceur', () {
    for (final (de, vers) in _tous) {
      final t = _trajet(de, vers);
      // Vitesse à l'écran, d'une image à l'autre, une fois la tête rejointe.
      Offset vitesse(double i) {
        final z = t.vueA(i, _depuis, _marges).zoom;
        final a = t.vueA(i, _depuis, _marges).centre;
        final b = t.vueA(i + 1 / 60, _depuis, _marges).centre;
        return Offset(
              xMercator(b.lon) - xMercator(a.lon),
              yMercator(b.lat) - yMercator(a.lat),
            ) *
            (512 * math.pow(2, z).toDouble());
      }

      for (var i = 0.6; i < t.duree - 2 / 60; i += 1 / 60) {
        final ecart = (vitesse(i + 1 / 60) - vitesse(i)).distance;
        expect(ecart, lessThan(2), reason: '$de à $vers, t=$i');
      }
      expect(vitesse(t.duree - 1 / 60).distance, lessThan(0.5));
    }
  });

  test('en arrière, le même chemin à l’envers', () {
    final (aller, retour) = (_trajet(0, 2), _trajet(2, 0));
    for (final part in [0.0, 0.2, 0.5, 0.8, 1.0]) {
      final (a, b) = (aller.lieuA(part), retour.lieuA(1 - part));
      expect(a.lon, closeTo(b.lon, 1e-9));
      expect(a.lat, closeTo(b.lat, 1e-9));
    }
  });

  test('sans arrêt : il passe par le chemin des étapes intermédiaires', () {
    final t = _trajet(0, 4);
    final vus = [for (var i = 0; i <= 4000; i++) t.lieuA(i / 4000)];
    for (final lieu in _lieux) {
      expect(
        vus.any(
          (v) =>
              (v.lon - lieu.lon).abs() < 1e-5 &&
              (v.lat - lieu.lat).abs() < 1e-5,
        ),
        isTrue,
      );
    }
  });

  group('taille d’un pin', () {
    test('le pin visé ne grandit qu’au contact', () {
      final t = _trajet(0, 1);
      expect(echelleEtape(1, 1, t.positionA(t.arrivee - 0.02)), 1);
      expect(
        echelleEtape(1, 1, t.positionA(t.arrivee + 0.1)),
        greaterThan(1.1),
      );
      expect(echelleEtape(1, 1, t.positionA(t.duree)), closeTo(1.4, 0.03));
    });
    test('le pin quitté reprend sa taille', () {
      final t = _trajet(2, 0);
      expect(echelleEtape(2, 0, t.positionA(0)), 1.4);
      expect(echelleEtape(2, 0, t.positionA(0.3)), 1);
    });
    test('au repos, ou sans position, l’étape courante est grande', () {
      expect(echelleEtape(1, 1, null), 1.4);
      expect(echelleEtape(0, 1, null), 1);
      expect(echelleEtape(1, 1, const PositionBalade.posee(1)), 1.4);
      // Choisie, mais le trajet n'a pas commencé : on est encore sur la 0.
      expect(echelleEtape(0, 1, const PositionBalade.posee(0)), 1.4);
      expect(echelleEtape(1, 1, const PositionBalade.posee(0)), 1);
    });
  });
}
