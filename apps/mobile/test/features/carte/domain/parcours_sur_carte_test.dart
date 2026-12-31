import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/features/carte/domain/parcours_sur_carte.dart';

const _a = (lat: 45.76, lon: 4.83);
const _b = (lat: 45.77, lon: 4.84);
const _c = (lat: 45.78, lon: 4.85);
const _coin = (lat: 45.765, lon: 4.83);

ParcoursSurCarte _parcours(int courante) => ParcoursSurCarte(
  id: 'p',
  courante: courante,
  etapes: const [
    EtapeSurCarte(slug: 'a', titre: 'A', lieu: _a),
    EtapeSurCarte(slug: 'b', titre: 'B', lieu: _b, trace: [_a, _coin, _b]),
    // Sans chemin dans le contenu : un trait droit.
    EtapeSurCarte(slug: 'c', titre: 'C', lieu: _c),
  ],
);

void main() {
  test('un chemin par paire d’étapes, droit s’il manque', () {
    expect(_parcours(0).segments, [
      [_a, _coin, _b],
      [_b, _c],
    ]);
  });

  test('tout : chaque lieu et chaque détour', () {
    expect(_parcours(0).tout.toSet(), {_a, _coin, _b, _c});
  });

  test('les abords : le chemin qui mène à l’étape courante', () {
    expect(_parcours(1).abords, [_a, _coin, _b]);
    expect(_parcours(2).abords, [_b, _c]);
  });

  test('les abords de la première étape : le chemin qui en part', () {
    expect(_parcours(0).abords, [_a, _coin, _b]);
  });
}
