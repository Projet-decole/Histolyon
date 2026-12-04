import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/features/carte/domain/frise_epoques.dart';
import 'package:mobile/features/carte/domain/pins_visibles.dart';

const _frise = FriseEpoques(
  epoques: [
    EpoqueFrise(
      slug: 'antiquite',
      libelle: 'Antiquité',
      borneDebut: -50,
      borneFin: 500,
    ),
    EpoqueFrise(
      slug: 'moyen_age',
      libelle: 'Moyen Âge',
      borneDebut: 500,
      borneFin: 1500,
    ),
    EpoqueFrise(
      slug: 'xixe_siecle',
      libelle: 'XIXe siècle',
      borneDebut: 1800,
      borneFin: 1900,
    ),
  ],
  periodes: [],
);

PinCarte _pin(String slug, String epoque) => PinCarte(
  slug: slug,
  titre: slug,
  categorie: 'Architecture',
  categorieSlug: 'architecture',
  epoques: [epoque],
  lat: 45.76,
  lon: 4.83,
);

final _pins = [
  _pin('fourviere', 'antiquite'),
  _pin('saint-jean', 'moyen_age'),
  _pin('voraces', 'xixe_siecle'),
];

List<String> _slugs(List<PinCarte> pins) => [for (final p in pins) p.slug];

void main() {
  test('au lancement (plage nulle), toute la frise : tous les pins', () {
    expect(_slugs(pinsDansPlage(_pins, _frise, null)), [
      'fourviere',
      'saint-jean',
      'voraces',
    ]);
  });

  test('R6 : seuls les pins des époques de la plage sont visibles', () {
    final plage = (depuis: 'xixe_siecle', jusqua: 'xixe_siecle');
    expect(_slugs(pinsDansPlage(_pins, _frise, plage)), ['voraces']);
  });

  test('CF2 : changer la plage change les pins affichés', () {
    final debut = (depuis: 'antiquite', jusqua: 'moyen_age');
    final fin = (depuis: 'moyen_age', jusqua: 'xixe_siecle');
    expect(_slugs(pinsDansPlage(_pins, _frise, debut)), [
      'fourviere',
      'saint-jean',
    ]);
    expect(_slugs(pinsDansPlage(_pins, _frise, fin)), [
      'saint-jean',
      'voraces',
    ]);
  });

  test('une plage sans pin donne une liste vide', () {
    expect(
      pinsDansPlage(
        [_pin('voraces', 'xixe_siecle')],
        _frise,
        (depuis: 'antiquite', jusqua: 'antiquite'),
      ),
      isEmpty,
    );
  });
}
