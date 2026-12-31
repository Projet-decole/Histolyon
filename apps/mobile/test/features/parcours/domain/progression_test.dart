import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/features/parcours/domain/progression.dart';

void main() {
  const depart = Progression(total: 4);

  test('au départ : étape 1 sur Y, rien de lu', () {
    expect(depart.numero, 1);
    expect(depart.derniere, isFalse);
    expect(depart.couranteLue, isFalse);
  });

  test('aller à une étape ne la marque pas lue (DEC-09)', () {
    final p = depart.lire(0).aller(2);
    expect(p.lues, {0});
    expect(p.numero, 3);
    expect(p.couranteLue, isFalse);
  });

  test('lire une étape la rend courante', () {
    final p = depart.lire(2);
    expect(p.courante, 2);
    expect(p.lues, {2});
    expect(p.couranteLue, isTrue);
  });

  test('revenir en arrière garde ce qui est lu', () {
    final p = depart.lire(0).lire(1).aller(0);
    expect(p.lues, {0, 1});
    expect(p.couranteLue, isTrue);
  });

  test('on ne sort jamais des bornes', () {
    expect(depart.aller(-1).courante, 0);
    expect(depart.aller(9).courante, 3);
    expect(depart.aller(9).derniere, isTrue);
    expect(depart.lire(9).lues, {3});
  });
}
