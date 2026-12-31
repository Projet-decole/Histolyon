// Fond de carte dessiné des vignettes (DEC-124) : le centre de Lyon en formes
// simples (eau, parcs, bâtiments, rues, noms de quartiers), que l'app peint
// avec les couleurs de la charte. Pas d'image, pas de seconde carte
// interactive.
//
// Lit `apps/mobile/assets/carte/lyon.pmtiles` (voir `tools/tuiles.dart`) et
// `apps/mobile/assets/contenu/contenu.json` ; écrit
// `apps/mobile/assets/carte/fond_dessine.json`, versionné. À relancer quand un
// lieu ou un parcours sort de la zone : un test le signale.
//
// Usage : dart run tools/gen_fond_dessine.dart

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'pmtiles.dart';
import 'tuiles.dart' show sortieLyon;

const cheminFond = 'apps/mobile/assets/carte/fond_dessine.json';
const _cheminContenu = 'apps/mobile/assets/contenu/contenu.json';

/// Zoom des tuiles lues : les bâtiments y sont tous, sans détail superflu.
const zoomFond = 14;

/// Unités par tuile dans le fichier écrit.
const uniteFond = 4096;

/// Ce qu'on garde autour des lieux, en part de tuile (environ 1,7 km de large
/// par tuile à Lyon).
const _margeX = 0.6, _margeY = 0.4;

const _vegetation = {
  'park', 'garden', 'grass', 'forest', 'wood', 'meadow', 'cemetery', //
  'golf_course', 'nature_reserve', 'recreation_ground', 'playground',
};
const _voiesMajeures = {'major_road', 'highway', 'medium_road'};
const _voiesMineures = {'minor_road', 'other'};

double tuileX(double lon) => (lon + 180) / 360 * (1 << zoomFond);
double tuileY(double lat) {
  final s = math.sin(lat * math.pi / 180);
  return (0.5 - math.log((1 + s) / (1 - s)) / (4 * math.pi)) * (1 << zoomFond);
}

/// Tous les points du contenu, en (longitude, latitude).
Iterable<(double, double)> pointsDuContenu(Map<String, dynamic> contenu) sync* {
  for (final pin in contenu['pins'] as List) {
    final l = (pin as Map)['localisation'] as Map;
    yield ((l['lon'] as num).toDouble(), (l['lat'] as num).toDouble());
  }
  for (final p in contenu['parcours'] as List) {
    for (final e in (p as Map)['etapes'] as List) {
      for (final c in ((e as Map)['trace_depuis_precedente'] as List?) ?? []) {
        yield (((c as List)[0] as num).toDouble(), (c[1] as num).toDouble());
      }
    }
  }
}

void main() {
  final tuiles = File(sortieLyon);
  if (!tuiles.existsSync()) {
    stderr.writeln('$sortieLyon absent : lancer dart run tools/tuiles.dart.');
    exitCode = 1;
    return;
  }
  final contenu = jsonDecode(
    File(_cheminContenu).readAsStringSync(),
  ) as Map<String, dynamic>;
  final fond = genererFond(Pmtiles(tuiles.readAsBytesSync()), contenu);
  File(cheminFond).writeAsStringSync('${jsonEncode(fond)}\n');
  stdout.writeln('$cheminFond : ${File(cheminFond).lengthSync() ~/ 1024} Ko.');
}

Map<String, Object> genererFond(Pmtiles pm, Map<String, dynamic> contenu) {
  final points = pointsDuContenu(contenu).toList();
  final xs = [for (final p in points) tuileX(p.$1)];
  final ys = [for (final p in points) tuileY(p.$2)];
  final ouest = xs.reduce(math.min) - _margeX;
  final est = xs.reduce(math.max) + _margeX;
  final nord = ys.reduce(math.min) - _margeY;
  final sud = ys.reduce(math.max) + _margeY;
  final (x0, y0) = (ouest.floor(), nord.floor());

  final couches = <String, List<List<int>>>{
    for (final c in const [
      'eau',
      'sol',
      'vegetation',
      'batiments',
      'voies_mineures',
      'voies_majeures',
    ])
      c: [],
  };
  final noms = <String, List<Object>>{};

  for (var tx = x0; tx <= est.floor(); tx++) {
    for (var ty = y0; ty <= sud.floor(); ty++) {
      final tuile = pm.tuile(zoomFond, tx, ty);
      if (tuile == null) continue;
      for (final MapEntry(key: couche, value: contenuCouche) in tuile.entries) {
        final e = uniteFond / contenuCouche.etendue;
        (int, int) place((int, int) p) => (
          (p.$1 * e).round() + (tx - x0) * uniteFond,
          (p.$2 * e).round() + (ty - y0) * uniteFond,
        );
        for (final o in contenuCouche.objets) {
          final nature = o.attributs['kind'];
          if (couche == 'places') {
            final nom =
                (o.attributs['name:fr'] ?? o.attributs['name']) as String?;
            // Quartiers seuls, comme sur la carte : Protomaps y classe aussi
            // les arrondissements.
            if (nature == 'neighbourhood' &&
                nom != null &&
                !nom.contains('rrondissement')) {
              final (x, y) = place(o.lignes.first.first);
              noms[nom] = [x, y, nom];
            }
            continue;
          }
          final cibles = switch ((couche, o.type)) {
            ('water', typePolygone) => ['eau'],
            ('landuse', typePolygone) => [
              'sol',
              if (_vegetation.contains(nature)) 'vegetation',
            ],
            ('buildings', typePolygone) => ['batiments'],
            ('roads', typeLigne) when _voiesMajeures.contains(nature) => [
              'voies_majeures',
            ],
            ('roads', typeLigne) when _voiesMineures.contains(nature) => [
              'voies_mineures',
            ],
            _ => const <String>[],
          };
          if (cibles.isEmpty) continue;
          for (final ligne in o.lignes) {
            final p = [for (final q in ligne) place(q)];
            bool dehors(bool Function((int, int)) test) => p.every(test);
            if (dehors((q) => q.$1 < (ouest - x0) * uniteFond) ||
                dehors((q) => q.$1 > (est - x0) * uniteFond) ||
                dehors((q) => q.$2 < (nord - y0) * uniteFond) ||
                dehors((q) => q.$2 > (sud - y0) * uniteFond)) {
              continue;
            }
            for (final c in cibles) {
              couches[c]!.add(_ecarts(p));
            }
          }
        }
      }
    }
  }
  return {
    '_genere': 'par tools/gen_fond_dessine.dart, ne pas modifier',
    '_attribution': '© OpenStreetMap contributors · Protomaps',
    'zoom': zoomFond,
    'unite': uniteFond,
    'x': x0,
    'y': y0,
    // Zone couverte, en unités.
    'zone': [
      for (final v in [ouest - x0, nord - y0, est - x0, sud - y0])
        (v * uniteFond).round(),
    ],
    'couches': couches,
    'noms': noms.values.toList(),
  };
}

/// Premier point, puis écarts : le fichier se compresse bien mieux.
List<int> _ecarts(List<(int, int)> points) {
  final r = <int>[];
  var (x, y) = (0, 0);
  for (final p in points) {
    r
      ..add(p.$1 - x)
      ..add(p.$2 - y);
    (x, y) = p;
  }
  return r;
}
