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

  test('un itinéraire qui s’arrête à la rue est prolongé jusqu’au pin', () {
    const rue = (lat: 45.7699, lon: 4.8399);
    const p = ParcoursSurCarte(
      id: 'p',
      courante: 0,
      etapes: [
        EtapeSurCarte(slug: 'a', titre: 'A', lieu: _a),
        EtapeSurCarte(slug: 'b', titre: 'B', lieu: _b, trace: [_coin, rue]),
      ],
    );
    expect(p.segments.single, [_a, _coin, rue, _b]);
  });

  test('recommencer n’est pas revenir en arrière', () {
    ParcoursSurCarte p(int courante, {bool lue = false}) => ParcoursSurCarte(
      id: 'p',
      courante: courante,
      etapes: [EtapeSurCarte(slug: 'a', titre: 'A', lieu: _a, lue: lue)],
    );
    expect(p(0).recommence(p(2, lue: true)), isTrue);
    expect(p(0, lue: true).recommence(p(2, lue: true)), isFalse);
    expect(p(1).recommence(p(0)), isFalse);
  });
}
