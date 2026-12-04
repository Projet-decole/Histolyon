import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/contenu/chargeur_contenu.dart';
import 'package:mobile/core/models/failure.dart';
import 'package:mobile/features/carte/data/pins_carte_repository.dart';

class _ChargeurFactice implements ChargeurContenu {
  _ChargeurFactice(this._contenu);
  final ContenuEmbarque? _contenu;

  @override
  Future<ContenuEmbarque> charger() async {
    final c = _contenu;
    if (c == null) throw const ContenuIndisponible('illisible');
    return c;
  }
}

const _epoque = EpoqueContenu(
  id: 'e',
  slug: 'xixe_siecle',
  libelle: 'XIXe siècle',
  borneDebut: 1800,
  borneFin: 1900,
  ordre: 0,
);

const _categorie = CategorieContenu(
  id: 'c',
  slug: 'architecture',
  libelle: 'Architecture',
  ordre: 0,
);

PinContenu _pin(
  String slug, {
  String categorie = 'architecture',
  List<String> epoques = const ['xixe_siecle'],
  PointContenu? localisation = const PointContenu(lat: 45.77, lon: 4.83),
}) => PinContenu(
  id: slug,
  slug: slug,
  titre: 'Titre $slug',
  categorie: categorie,
  epoques: epoques,
  sources: const [],
  localisation: localisation,
  teaser: '',
  narration: '',
  postNarratif: const [],
);

Future<Result<List<PinCarte>>> _lire(List<PinContenu> pins) =>
    PinsCarteRepository(
      _ChargeurFactice(
        ContenuEmbarque(
          epoques: const [_epoque],
          categories: const [_categorie],
          sources: const [],
          pins: pins,
        ),
      ),
    ).pins();

void main() {
  test(
    'un pin localisé arrive avec sa catégorie, son époque et sa position',
    () async {
      final resultat = await _lire([_pin('voraces')]);

      final pin = (resultat as Ok<List<PinCarte>>).value.single;
      expect(pin.slug, 'voraces');
      expect(pin.titre, 'Titre voraces');
      expect(pin.categorie, 'Architecture');
      expect(pin.categorieSlug, 'architecture');
      expect(pin.epoques, ['xixe_siecle']);
      expect(pin.lat, 45.77);
      expect(pin.lon, 4.83);
    },
  );

  test(
    "CF6 : un pin sans coordonnées n'est pas sur la carte (INV-09)",
    () async {
      final resultat = await _lire([_pin('sans-lieu', localisation: null)]);

      expect((resultat as Ok<List<PinCarte>>).value, isEmpty);
    },
  );

  test('R1 : un pin sans catégorie ou sans époque connue est écarté', () async {
    final resultat = await _lire([
      _pin('sans-categorie', categorie: 'inconnue'),
      _pin('sans-epoque', epoques: const ['inconnue']),
      _pin('garde'),
    ]);

    expect(
      [for (final p in (resultat as Ok<List<PinCarte>>).value) p.slug],
      ['garde'],
    );
  });

  test('un contenu illisible devient un échec, pas une exception', () async {
    final resultat = await PinsCarteRepository(_ChargeurFactice(null)).pins();

    expect(resultat, isA<Err<List<PinCarte>>>());
  });
}
