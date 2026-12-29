import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/features/parcours/domain/fiche_parcours.dart';
import 'package:mobile/features/parcours/presentation/formats_parcours.dart';

void main() {
  test('durée', () {
    expect(formaterDuree(40), '40 min');
    expect(formaterDuree(60), '1 h');
    expect(formaterDuree(65), '1 h 05');
    expect(formaterDuree(90), '1 h 30');
  });

  test('distance : virgule décimale (GUIDE-REDACTION R38)', () {
    expect(formaterDistance(600), '600 m');
    expect(formaterDistance(2600), '2,6 km');
    expect(formaterDistance(3000), '3 km');
    // L'arrondi ne laisse jamais « 1000 m » ni « 3,0 km ».
    expect(formaterDistance(999), '999 m');
    expect(formaterDistance(2980), '3 km');
  });

  test('densité', () {
    expect(Densite.values.map(libelleDensite), [
      'Lecture légère',
      'Lecture moyenne',
      'Lecture dense',
    ]);
  });
}
