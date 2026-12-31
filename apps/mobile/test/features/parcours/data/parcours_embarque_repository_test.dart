import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/contenu/chargeur_contenu.dart';
import 'package:mobile/core/models/failure.dart';
import 'package:mobile/features/parcours/data/parcours_embarque_repository.dart';

class _ChargeurFactice extends ChargeurContenu {
  _ChargeurFactice(this.contenu);

  final ContenuEmbarque? contenu;

  @override
  Future<ContenuEmbarque> charger() async =>
      contenu ?? (throw const ContenuIndisponible('illisible'));
}

EpoqueContenu _epoque(String slug, int ordre) => EpoqueContenu(
  id: slug,
  slug: slug,
  libelle: 'Libellé $slug',
  borneDebut: ordre,
  borneFin: ordre + 1,
  ordre: ordre,
);

PinContenu _pin(String slug, String epoque) => PinContenu(
  id: 'id-$slug',
  slug: slug,
  titre: 'Titre $slug',
  categorie: 'anecdote',
  epoques: [epoque],
  sources: const [],
  localisation: const PointContenu(lat: 45.76, lon: 4.83),
  teaser: 'Teaser $slug',
  narration: 'n',
  postNarratif: const [],
);

ContenuEmbarque _contenu({
  List<String> etapes = const ['b', 'a'],
  String densite = 'legere',
  bool avecParcours = true,
}) => ContenuEmbarque(
  epoques: [_epoque('ancienne', 1), _epoque('recente', 2)],
  categories: const [
    CategorieContenu(id: 'c', slug: 'anecdote', libelle: 'Anecdote', ordre: 1),
  ],
  sources: const [],
  pins: [_pin('a', 'ancienne'), _pin('b', 'recente')],
  parcours: [
    if (avecParcours)
      ParcoursContenu(
        id: 'par1',
        slug: 'p',
        titre: 'Parcours',
        epoques: const ['recente', 'ancienne'],
        densite: densite,
        teaser: 'Teaser',
        conclusion: null,
        dureeMinutes: 40,
        etapes: [
          for (final (i, pin) in etapes.indexed)
            EtapeContenu(
              position: i + 1,
              pin: pin,
              introduction: 'Intro $pin',
              trace: [if (i > 0) const PointContenu(lat: 45.75, lon: 4.82)],
            ),
        ],
      ),
  ],
);

Future<Result<List<Parcours>>> _lire(ContenuEmbarque? contenu) =>
    ParcoursEmbarqueRepository(_ChargeurFactice(contenu)).tous();

void main() {
  test('résout le pin, la catégorie et l’époque de chaque étape', () async {
    final p = (await _lire(_contenu()) as Ok<List<Parcours>>).value.single;

    expect(p.titre, 'Parcours');
    expect(p.densite, Densite.legere);
    expect(p.dureeMinutes, 40);
    expect(p.distanceMetres, isNull);
    expect(p.etapes.map((e) => e.titre), ['Titre b', 'Titre a']);
    final e = p.etapes.first;
    expect((e.position, e.pinId, e.pinSlug), (1, 'id-b', 'b'));
    expect(e.categorie, 'Anecdote');
    expect(e.epoque, 'Libellé recente');
    expect(e.introduction, 'Intro b');
    expect(e.epoqueSlug, 'recente');
    expect(e.lieu, (lat: 45.76, lon: 4.83));
    expect(e.trace, isEmpty);
    expect(p.etapes.last.trace, [(lat: 45.75, lon: 4.82)]);
  });

  test('les époques traversées suivent l’ordre du slider', () async {
    final p = (await _lire(_contenu()) as Ok<List<Parcours>>).value.single;
    expect(p.epoques, ['Libellé ancienne', 'Libellé recente']);
  });

  test(
    'sans parcours dans le contenu : une liste vide, pas une erreur',
    () async {
      final r = await _lire(_contenu(avecParcours: false));
      expect((r as Ok<List<Parcours>>).value, isEmpty);
    },
  );

  test('un contenu illisible, ou qui cite un pin ou une '
      'densité inconnus est une Failure, jamais une exception', () async {
    expect(await _lire(null), isA<Err<List<Parcours>>>());
    expect(
      await _lire(_contenu(etapes: ['a', 'x'])),
      isA<Err<List<Parcours>>>(),
    );
    expect(await _lire(_contenu(densite: 'x')), isA<Err<List<Parcours>>>());
  });
}
