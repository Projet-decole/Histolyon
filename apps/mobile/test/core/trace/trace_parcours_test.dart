import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/trace/trace_parcours.dart';

double _longueur(List<Path> traces) => traces
    .expand((t) => t.computeMetrics())
    .fold(0, (somme, m) => somme + m.length);

void main() {
  // Deux chemins de 100 et 200 points.
  const segments = [
    [Offset.zero, Offset(100, 0)],
    [Offset(100, 0), Offset(100, 150), Offset(150, 150)],
  ];

  test('au départ, tout reste à parcourir', () {
    final t = partager(segments, 0);
    expect(_longueur(t.fait), 0);
    expect(_longueur(t.reste), closeTo(300, 0.1));
  });

  test('l’avancement se compte en étapes, pas en mètres', () {
    final t = partager(segments, 1);
    expect(_longueur(t.fait), closeTo(100, 0.1));
    expect(_longueur(t.reste), closeTo(200, 0.1));
  });

  test('entre deux étapes, le chemin est coupé à la bonne fraction', () {
    final t = partager(segments, 1.25);
    expect(_longueur(t.fait), closeTo(150, 0.1));
    expect(_longueur(t.reste), closeTo(150, 0.1));
  });

  test('à la fin, rien ne reste ; au-delà, rien de plus', () {
    for (final avancement in [2.0, 5.0]) {
      final t = partager(segments, avancement);
      expect(_longueur(t.fait), closeTo(300, 0.1));
      expect(_longueur(t.reste), 0);
    }
  });

  test('un chemin vide ou d’un seul point ne casse rien', () {
    final t = partager(const [
      [],
      [Offset.zero],
    ], 1);
    expect(_longueur(t.fait) + _longueur(t.reste), 0);
  });
}
