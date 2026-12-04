import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/contenu/chargeur_contenu.dart';
import 'package:mobile/core/models/failure.dart';
import 'package:mobile/features/carte/data/frise_repository.dart';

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

EpoqueContenu _epoque(String slug, int ordre) => EpoqueContenu(
  id: slug,
  slug: slug,
  libelle: 'Libellé $slug',
  borneDebut: ordre * 100,
  borneFin: ordre * 100 + 100,
  ordre: ordre,
);

void main() {
  test('lit les époques dans l’ordre du slider, avec leurs périodes', () async {
    final repo = FriseRepository(
      _ChargeurFactice(
        ContenuEmbarque(
          epoques: [_epoque('b', 2), _epoque('a', 0), _epoque('c', 3)],
          periodes: const [
            PeriodeContenu(
              id: 'p',
              slug: 'p',
              libelle: 'P',
              ordre: 1,
              epoques: ['a', 'b', 'c'],
            ),
          ],
          categories: const [],
          sources: const [],
          pins: const [],
        ),
      ),
    );

    final resultat = await repo.frise();

    final frise = (resultat as Ok).value as dynamic;
    expect([for (final e in frise.epoques) e.slug], ['a', 'b', 'c']);
    expect(frise.periodes.single.libelle, 'P');
  });

  test('un contenu illisible devient un échec, pas une exception', () async {
    final resultat = await FriseRepository(_ChargeurFactice(null)).frise();

    expect(resultat, isA<Err>());
  });
}
