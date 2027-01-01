import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/trace/position_balade.dart';

void main() {
  PositionBalade enRoute(double part) => PositionBalade(
    avancement: 1 + 2 * part,
    depart: 1,
    cible: 3,
    part: part,
    temps: 0.5,
  );

  test('sans carte, on est toujours arrivé', () {
    expect(estArrive(null, 2), isTrue);
    expect(partVers(null, 2), 1);
  });

  test('posé sur une étape, on est en route vers toute autre', () {
    const p = PositionBalade.posee(1);
    expect(estArrive(p, 1), isTrue);
    expect(estArrive(p, 2), isFalse);
    expect(partVers(p, 2), 0);
  });

  test('en chemin, la part est celle du trajet entier', () {
    expect(estArrive(enRoute(0.5), 3), isFalse);
    expect(partVers(enRoute(0.5), 3), 0.5);
    // Une autre étape vient d'être choisie : ce trajet-là n'a pas commencé.
    expect(partVers(enRoute(0.5), 0), 0);
    expect(estArrive(enRoute(1), 3), isTrue);
  });

  test('passer devant une étape n’est pas y arriver', () {
    // À mi-chemin de 1 à 3, on est exactement sur la 2.
    expect(enRoute(0.5).avancement, 2);
    expect(estArrive(enRoute(0.5), 2), isFalse);
  });

  group('cheminEntre', () {
    const a = (lat: 45.76, lon: 4.83);
    const b = (lat: 45.77, lon: 4.84);
    const rueA = (lat: 45.7601, lon: 4.8301);
    const rueB = (lat: 45.7699, lon: 4.8399);

    test('prolonge l’itinéraire jusqu’aux deux pins (DEC-125)', () {
      expect(cheminEntre(a, const [rueA, rueB], b), [a, rueA, rueB, b]);
    });
    test('ne répète pas un pin déjà au bout', () {
      expect(cheminEntre(a, const [a, rueB, b], b), [a, rueB, b]);
    });
    test('tout droit si le contenu n’en donne pas', () {
      expect(cheminEntre(a, const [], b), [a, b]);
    });
  });
}
