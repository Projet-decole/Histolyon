import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/session/session_providers.dart';
import 'package:mobile/features/carte/domain/pins_visibles.dart';

const _pin = PinCarte(
  slug: 'voraces',
  titre: 'La Cour des Voraces',
  categorie: 'Architecture',
  categorieSlug: 'architecture',
  epoques: ['xixe_siecle'],
  lat: 45.77,
  lon: 4.83,
);

ProviderContainer _conteneur() => ProviderContainer(
  overrides: [
    pinsCarteProvider.overrideWith((ref) async => [_pin]),
  ],
);

void main() {
  test('sans pin courant, aucun aperçu', () async {
    final c = _conteneur();
    addTearDown(c.dispose);

    expect(await c.read(pinSelectionneProvider.future), isNull);
  });

  test('le pin courant donne le pin de l’aperçu', () async {
    final c = _conteneur();
    addTearDown(c.dispose);

    c.read(pinCourantProvider.notifier).definir('voraces');

    expect(
      (await c.read(pinSelectionneProvider.future))?.titre,
      'La Cour des Voraces',
    );
  });

  test("R9 : un pin introuvable n'ouvre pas d'aperçu", () async {
    final c = _conteneur();
    addTearDown(c.dispose);

    c.read(pinCourantProvider.notifier).definir('retire');

    expect(await c.read(pinSelectionneProvider.future), isNull);
  });
}
