import 'dart:math' as math;

import 'package:flutter/animation.dart' show Cubic, Curves;
import 'package:flutter/painting.dart' show EdgeInsets, Offset, Size;
import 'package:flutter/physics.dart';
import 'package:maplibre/maplibre.dart' show Geographic;

import '../../../core/trace/position_balade.dart';
import '../../../core/trace/projection.dart';
import 'cadrage_carte.dart';

export '../../../core/trace/position_balade.dart';

typedef Vue = ({Geographic centre, double zoom});

/// Le panneau se replie avant que la tête du tracé parte (secondes).
const _attente = 0.35;

/// Temps de raccord entre la vue de départ et la carte qui suit la tête.
const _raccord = 0.6;

/// Ce qui suit l'arrivée : le pin, l'onde, le panneau qui se rouvre.
const _suite = 0.6;

/// Resserre les pas : sous 1, chacun est plus court que le précédent.
const _serrage = 0.72;

/// Longueur à l'écran d'un pas, en points logiques, chemin entier cadré.
const _longueurPas = 30;

/// Chemin (en mètres) que la carte montre sans reculer.
const _sansRecul = 350;

/// Recul le plus fort, en niveaux de zoom, sur un chemin d'une étape.
const _reculMax = 1.3;

/// Le trajet jusqu'à une étape (TOK-CHO-TRAJET-ETAPE, DEC-125) : le même vers
/// l'avant et vers l'arrière, d'un seul élan même s'il passe devant d'autres
/// étapes. La tête du tracé avance en pas de plus en plus serrés ; la carte la
/// suit d'un mouvement continu. Pur calcul : chaque valeur ne dépend que du
/// temps, en secondes.
class TrajetEtapes {
  factory TrajetEtapes({
    required List<List<PointTrace>> segments,
    required double de,
    required int vers,
    required Size ecran,
  }) {
    final chemin = _extraire(segments, de, vers.toDouble());
    final points = [for (final p in chemin) p.lieu];
    final cumul = <double>[0];
    for (var i = 1; i < points.length; i++) {
      cumul.add(cumul.last + (points[i] - points[i - 1]).distance);
    }
    final cadre = cadrerSur(
      [for (final p in points) _versPoint(p)],
      ecran,
      // Le panneau n'entre pas en compte : le rythme ne dépend que du chemin.
      EdgeInsets.symmetric(
        horizontal: ecran.width * 0.1,
        vertical: ecran.height * 0.25,
      ),
    );
    final longueur = cumul.last * 512 * math.pow(2, cadre.zoom);
    final n = (longueur / _longueurPas).round().clamp(7, 14);
    final marche = 0.5 + n * 0.085;
    return TrajetEtapes._(
      depart: de,
      vers: vers,
      ecran: ecran,
      points: points,
      avancements: [for (final p in chemin) p.avancement],
      cumul: cumul,
      zoomCadre: cadre.zoom,
      instants: [
        for (var i = 1; i <= n; i++)
          _attente + marche * math.pow(i / n, _serrage),
      ],
    );
  }

  TrajetEtapes._({
    required this.depart,
    required this.vers,
    required this._ecran,
    required this._points,
    required this._avancements,
    required this._cumul,
    required this._zoomCadre,
    required this.instants,
  });

  final double depart;
  final int vers;

  /// L'instant où chaque pas se pose ; le dernier touche le pin.
  final List<double> instants;

  final Size _ecran;

  /// Le chemin en fractions du monde, dans le sens de la marche ; pour chaque
  /// point, l'avancement en étapes et la distance depuis le départ.
  final List<Offset> _points;
  final List<double> _avancements;
  final List<double> _cumul;
  final double _zoomCadre;

  double get arrivee => instants.last;
  double get duree => arrivee + _suite;

  /// Nombre de pas posés à l'instant [t].
  int pasFaitsA(double t) => instants.where((i) => i <= t).length;

  PositionBalade positionA(double t) {
    final part = _partA(t);
    return PositionBalade(
      avancement: part >= 1 ? vers.toDouble() : _a(part).avancement,
      depart: depart,
      cible: vers,
      part: part,
      temps: t,
      depuisArrivee: t >= arrivee ? t - arrivee : null,
    );
  }

  /// Le lieu à la part [part] du chemin.
  PointTrace lieuA(double part) => _versPoint(_a(part).lieu);

  PointTrace teteA(double t) => lieuA(_partA(t));

  /// La carte à l'instant [t], partie de [depuis]. [marges] : ce qui couvre la
  /// carte en ce moment même, le panneau changeant de taille en chemin.
  Vue vueA(double t, Vue depuis, EdgeInsets marges) {
    final u = ((t - _attente) / (arrivee - _attente)).clamp(0.0, 1.0);
    // Même allure que les pas, sans leurs à-coups.
    final lieu = _adouci(math.pow(u, 1 / _serrage).toDouble());
    final arrive = vueFinale(marges).zoom;
    // Le recul se referme juste après le contact.
    final c = (t / (arrivee + _suite / 2)).clamp(0.0, 1.0);
    final zoom =
        arrive - _recul(arrive) * math.pow(math.sin(math.pi * c), 2).toDouble();
    return vueEntre(
      depuis,
      _centrer(lieu, zoom, marges),
      Curves.easeInOut.transform((t / _raccord).clamp(0.0, 1.0)),
    );
  }

  /// Le pin visé au milieu de la zone libre.
  Vue vueFinale(EdgeInsets marges) => _centrer(
    _points.last,
    math.max(zoomRecadrageMax, zoomCouvrant(_ecran)),
    marges,
  );

  Vue _centrer(Offset lieu, double zoom, EdgeInsets marges) {
    final monde = 512 * math.pow(2, zoom);
    return (
      centre: contraindre(
        versGeo(
          lieu.dx + (marges.right - marges.left) / 2 / monde,
          lieu.dy + (marges.bottom - marges.top) / 2 / monde,
        ),
        bornesDuCentre(_ecran, zoom),
      ),
      zoom: zoom,
    );
  }

  double _recul(double zoomArrive) {
    final metres =
        _cumul.last * 40075017 * math.cos(45.76 * math.pi / 180); // à Lyon
    final voulu = math.log(metres / _sansRecul) / math.ln2;
    // Plusieurs étapes d'un coup : la carte recule davantage, pour que les
    // rues ne défilent pas trop vite, sans dépasser le chemin entier.
    final etapes = (vers - depart).abs();
    final limite = etapes <= 1
        ? _reculMax
        : math.max(_reculMax, zoomArrive - _zoomCadre);
    return voulu.clamp(0.0, limite);
  }

  double _partA(double t) {
    final faits = pasFaitsA(t);
    final n = instants.length;
    if (faits == n) return 1;
    final debut = faits == 0 ? _attente : instants[faits - 1];
    final x = ((t - debut) / (instants[faits] - debut)).clamp(0.0, 1.0);
    return (faits + Curves.easeInOutCubic.transform(x)) / n;
  }

  ({Offset lieu, double avancement}) _a(double part) {
    final d = part.clamp(0.0, 1.0) * _cumul.last;
    var i = 1;
    while (i < _points.length - 1 && _cumul[i] < d) {
      i++;
    }
    final l = _cumul[i] - _cumul[i - 1];
    final x = l == 0 ? 1.0 : ((d - _cumul[i - 1]) / l).clamp(0.0, 1.0);
    return (
      lieu: Offset.lerp(_points[i - 1], _points[i], x)!,
      avancement:
          _avancements[i - 1] + (_avancements[i] - _avancements[i - 1]) * x,
    );
  }

  /// Le chemin de la carte : les rues, arrondies pour ne pas secouer. Il se
  /// pose en douceur sur l'arrivée.
  Offset _adouci(double part) {
    var somme = Offset.zero;
    var poids = 0.0;
    for (var k = -8; k <= 8; k++) {
      final w = math.exp(-k * k / 24);
      somme += _a(part + k * 0.025).lieu * w;
      poids += w;
    }
    final fin = Curves.easeInOut.transform(((part - 0.7) / 0.3).clamp(0, 1));
    return Offset.lerp(somme / poids, _points.last, fin)!;
  }

  /// Le chemin entre deux avancements, dans le sens de la marche.
  static List<({Offset lieu, double avancement})> _extraire(
    List<List<PointTrace>> segments,
    double de,
    double vers,
  ) {
    final tout = <({Offset lieu, double avancement})>[];
    for (final (s, points) in segments.indexed) {
      final xy = [
        for (final p in points) Offset(xMercator(p.lon), yMercator(p.lat)),
      ];
      var total = 0.0;
      for (var i = 1; i < xy.length; i++) {
        total += (xy[i] - xy[i - 1]).distance;
      }
      var fait = 0.0;
      for (final (i, p) in xy.indexed) {
        if (i > 0) fait += (p - xy[i - 1]).distance;
        if (i == 0 && s > 0) continue; // déjà là : la fin du précédent
        tout.add((
          lieu: p,
          avancement: i == xy.length - 1
              ? s + 1.0
              : s + (total == 0 ? 0 : fait / total),
        ));
      }
    }
    ({Offset lieu, double avancement}) couper(double ou) {
      for (var i = 1; i < tout.length; i++) {
        final (a, b) = (tout[i - 1], tout[i]);
        if (ou > b.avancement) continue;
        final e = b.avancement - a.avancement;
        return (
          lieu: Offset.lerp(
            a.lieu,
            b.lieu,
            e == 0 ? 1 : (ou - a.avancement) / e,
          )!,
          avancement: ou,
        );
      }
      return tout.last;
    }

    final (bas, haut) = (math.min(de, vers), math.max(de, vers));
    final chemin = [
      couper(bas),
      for (final p in tout)
        if (p.avancement > bas && p.avancement < haut) p,
      couper(haut),
    ];
    return vers >= de ? chemin : chemin.reversed.toList();
  }

  static PointTrace _versPoint(Offset p) {
    final g = versGeo(p.dx, p.dy);
    return (lat: g.lat, lon: g.lon);
  }
}

/// TOK-CRV-SPRING-NET (MOUVEMENT.md), avec l'élan du tracé qui arrive.
final _ressort = SpringSimulation(
  const SpringDescription(mass: 1, stiffness: 300, damping: 20),
  0,
  1,
  9,
);

/// Étape courante agrandie (TOK-MAP-CONTEXTE-PARCOURS-VERS-PIN).
const _agrandi = 0.4;

/// Échelle du pin de l'étape [index] : celui que l'on vise grandit quand le
/// tracé le touche, celui que l'on quitte reprend sa taille.
double echelleEtape(int index, int courante, PositionBalade? p) {
  if (p == null) return index == courante ? 1 + _agrandi : 1;
  if (p.cible == index && p.part >= 1) {
    final t = p.depuisArrivee;
    return 1 + _agrandi * (t == null ? 1 : _ressort.x(t));
  }
  if (p.depart == index && p.part < 1) {
    final u = (p.temps / 0.25).clamp(0.0, 1.0);
    return 1 + _agrandi * (1 - const Cubic(0, 0, 0.2, 1).transform(u));
  }
  return 1;
}
