import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/features/parcours/domain/progression.dart';

void main() {
  const depart = Progression(total: 4);
  List<StatutEtape> statuts(Progression p) => [
    for (var i = 0; i < p.total; i++) p.statutDe(i),
  ];

  test('au départ : étape 1 sur Y, les autres à venir', () {
    expect(depart.numero, 1);
    expect(depart.premiere, isTrue);
    expect(depart.derniere, isFalse);
    expect(statuts(depart), [
      StatutEtape.courante,
      StatutEtape.aVenir,
      StatutEtape.aVenir,
      StatutEtape.aVenir,
    ]);
  });

  test('une étape passée sans être ouverte est sautée, pas vue (DEC-09)', () {
    final p = depart.voir(0).aller(1).aller(2);
    expect(p.vues, {0});
    expect(p.numero, 3);
    expect(statuts(p), [
      StatutEtape.vue,
      StatutEtape.sautee,
      StatutEtape.courante,
      StatutEtape.aVenir,
    ]);
  });

  test('revenir en arrière ne change ni les vues ni ce qui a été passé', () {
    final p = depart.voir(0).aller(1).aller(2).aller(0);
    expect(p.vues, {0});
    expect(statuts(p), [
      StatutEtape.courante,
      StatutEtape.sautee,
      StatutEtape.aVenir,
      StatutEtape.aVenir,
    ]);
  });

  test('une étape sautée devient vue si on l’ouvre ensuite', () {
    final p = depart.aller(1).aller(2).voir(1).aller(2);
    expect(p.vues, {1});
    expect(p.statutDe(1), StatutEtape.vue);
  });

  test('on ne sort jamais des bornes', () {
    expect(depart.aller(-1).courante, 0);
    expect(depart.aller(9).courante, 3);
    expect(depart.aller(9).derniere, isTrue);
  });
}
