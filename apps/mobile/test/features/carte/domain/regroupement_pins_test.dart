import 'dart:ui' show Offset;

import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/features/carte/domain/pins_visibles.dart';
import 'package:mobile/features/carte/domain/regroupement_pins.dart';

PinCarte _pin(String slug, double lat, double lon) => PinCarte(
  slug: slug,
  titre: slug,
  categorie: 'Architecture',
  categorieSlug: 'architecture',
  epoques: const ['xixe_siecle'],
  lat: lat,
  lon: lon,
);

List<List<String>> _slugs(List<GroupePins> groupes) => [
  for (final g in groupes) [for (final p in g.pins) p.slug],
];

void main() {
  final a = _pin('a', 45.76, 4.83);
  final b = _pin('b', 45.78, 4.85);
  final c = _pin('c', 45.70, 4.90);

  test(
    'DEC-114 : deux pins dont les pastilles se chevauchent se regroupent',
    () {
      final groupes = regrouper([
        (pin: a, ecran: const Offset(100, 100)),
        (pin: b, ecran: const Offset(130, 110)),
        (pin: c, ecran: const Offset(300, 400)),
      ]);

      expect(_slugs(groupes), [
        ['a', 'b'],
        ['c'],
      ]);
    },
  );

  test('à une zone de toucher ou plus, les pins restent séparés', () {
    final groupes = regrouper([
      (pin: a, ecran: const Offset(100, 100)),
      (pin: b, ecran: const Offset(100 + distanceRegroupement, 100)),
    ]);

    expect(_slugs(groupes), [
      ['a'],
      ['b'],
    ]);
  });

  test('au zoom maximal, aucun regroupement', () {
    final groupes = regrouper([
      (pin: a, ecran: const Offset(100, 100)),
      (pin: b, ecran: const Offset(100, 100)),
    ], actif: false);

    expect(_slugs(groupes), [
      ['a'],
      ['b'],
    ]);
  });

  test("le centre d'un groupe est la moyenne de ses pins", () {
    final g = regrouper([
      (pin: a, ecran: const Offset(100, 100)),
      (pin: b, ecran: const Offset(110, 100)),
    ]).single;

    expect(g.lat, closeTo(45.77, 1e-9));
    expect(g.lon, closeTo(4.84, 1e-9));
    expect(g.estCluster, isTrue);
  });

  test('QO-503 : le compteur s’abrège au-delà de 99', () {
    expect(libelleCompteur(2), '2');
    expect(libelleCompteur(99), '99');
    expect(libelleCompteur(100), '99+');
  });
}
