import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../trace/projection.dart';

part 'fond_dessine.g.dart';

const cheminFondDessine = 'assets/carte/fond_dessine.json';

/// Une ligne ou un contour, avec son encombrement pour écarter vite ce qui
/// est hors du cadre.
typedef FormeFond = ({List<Offset> points, Rect cadre});

/// Le centre de Lyon en formes simples (DEC-124), produit par
/// `tools/gen_fond_dessine.dart`. Tout est en fractions du monde
/// (`projection.dart`) multipliées par [echelle].
class FondDessine {
  const FondDessine({
    required this.echelle,
    required this.origine,
    required this.zone,
    required this.couches,
    required this.noms,
  });

  factory FondDessine.depuisJson(String texte) {
    final j = jsonDecode(texte) as Map<String, dynamic>;
    final unite = j['unite'] as int;
    final zone = (j['zone'] as List).cast<int>();
    return FondDessine(
      echelle: unite * math.pow(2, j['zoom'] as int).toDouble(),
      origine: Offset(
        (j['x'] as int) * unite.toDouble(),
        (j['y'] as int) * unite.toDouble(),
      ),
      zone: Rect.fromLTRB(
        zone[0].toDouble(),
        zone[1].toDouble(),
        zone[2].toDouble(),
        zone[3].toDouble(),
      ),
      couches: {
        for (final MapEntry(:key, :value)
            in (j['couches'] as Map<String, dynamic>).entries)
          key: [for (final f in value as List) _forme((f as List).cast<int>())],
      },
      noms: [
        for (final n in j['noms'] as List)
          (
            lieu: Offset(((n as List)[0] as int) + 0.0, (n[1] as int) + 0.0),
            nom: n[2] as String,
          ),
      ],
    );
  }

  /// Unités du dessin dans la largeur du monde.
  final double echelle;

  /// Coin nord-ouest du dessin, en unités depuis l'origine du monde.
  final Offset origine;

  /// Ce que le dessin couvre, en unités.
  final Rect zone;
  final Map<String, List<FormeFond>> couches;
  final List<({Offset lieu, String nom})> noms;

  /// [p] en unités du dessin.
  Offset placer(PointTrace p) =>
      Offset(xMercator(p.lon), yMercator(p.lat)) * echelle - origine;

  /// Les formes de [couche] qui touchent [cadre], réunies.
  Path chemin(String couche, Rect cadre, {required bool ferme}) {
    final chemin = Path();
    for (final f in couches[couche] ?? const <FormeFond>[]) {
      if (_touche(f.cadre, cadre)) chemin.addPolygon(f.points, ferme);
    }
    return chemin;
  }
}

/// `Rect.overlaps` refuse un rectangle plat : une rue droite en est un.
bool _touche(Rect a, Rect b) =>
    a.left <= b.right &&
    a.right >= b.left &&
    a.top <= b.bottom &&
    a.bottom >= b.top;

FormeFond _forme(List<int> ecarts) {
  final points = <Offset>[];
  var (x, y) = (0, 0);
  var (g, h, d, b) = (1 << 30, 1 << 30, -(1 << 30), -(1 << 30));
  for (var i = 0; i < ecarts.length; i += 2) {
    x += ecarts[i];
    y += ecarts[i + 1];
    points.add(Offset(x.toDouble(), y.toDouble()));
    (g, d) = (math.min(g, x), math.max(d, x));
    (h, b) = (math.min(h, y), math.max(b, y));
  }
  return (
    points: points,
    cadre: Rect.fromLTRB(
      g.toDouble(),
      h.toDouble(),
      d.toDouble(),
      b.toDouble(),
    ),
  );
}

/// Le fond, lu une fois. Sans lui (fichier illisible), les dessins gardent
/// leur tracé et leurs étapes sur un fond uni.
///
/// Le cache est ici, pas dans l'AssetBundle : voir `ChargeurContenu`.
@Riverpod(keepAlive: true, retry: _sansNouvelEssai)
Future<FondDessine> fondDessine(Ref ref) async => FondDessine.depuisJson(
  await rootBundle.loadString(cheminFondDessine, cache: false),
);

Duration? _sansNouvelEssai(int essai, Object erreur) => null;
