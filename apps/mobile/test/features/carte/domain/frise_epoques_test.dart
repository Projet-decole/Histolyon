import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/features/carte/domain/frise_epoques.dart';

FriseEpoques _frise() => const FriseEpoques(
  epoques: [
    EpoqueFrise(slug: 'a', libelle: 'A', borneDebut: 0, borneFin: 10),
    EpoqueFrise(slug: 'b', libelle: 'B', borneDebut: 10, borneFin: 20),
    EpoqueFrise(slug: 'c', libelle: 'C', borneDebut: 20, borneFin: 30),
  ],
  periodes: [
    PeriodeFrise(slug: 'p1', libelle: 'Période 1', epoques: ['a', 'b']),
    PeriodeFrise(slug: 'p2', libelle: 'Période 2', epoques: ['c']),
  ],
);

void main() {
  final frise = _frise();

  group('indices d’une plage', () {
    test('sans plage : toute la frise (DEC-112, au lancement)', () {
      expect(frise.indices(null), (depuis: 0, jusqua: 2));
    });

    test('une plage connue donne ses positions', () {
      expect(frise.indices((depuis: 'b', jusqua: 'c')), (depuis: 1, jusqua: 2));
    });

    test('une époque inconnue retombe sur toute la frise', () {
      expect(frise.indices((depuis: 'x', jusqua: 'c')), (depuis: 0, jusqua: 2));
    });
  });

  test('plage() traduit des positions en slugs', () {
    expect(frise.plage(1, 1), (depuis: 'b', jusqua: 'b'));
  });

  group('période d’une plage (titre et apparence)', () {
    test('une plage dans une période donne cette période', () {
      expect(frise.periodeDe(0, 1)?.libelle, 'Période 1');
      expect(frise.periodeDe(2, 2)?.libelle, 'Période 2');
    });

    test('une plage à cheval sur deux périodes n’en a aucune', () {
      expect(frise.periodeDe(1, 2), isNull);
    });
  });

  test('slugsDans() liste les époques de la plage, dans l’ordre', () {
    expect(frise.slugsDans(1, 2), ['b', 'c']);
  });

  test('caler() ramène une position sur l’époque la plus proche', () {
    expect(frise.caler(1.4), 1);
    expect(frise.caler(1.6), 2);
    expect(frise.caler(-0.3), 0);
    expect(frise.caler(9), 2);
  });

  group('fenêtre visible de la frise (R12, R13)', () {
    final longue = FriseEpoques(
      epoques: [
        for (var i = 0; i < 8; i++)
          EpoqueFrise(
            slug: 'e$i',
            libelle: 'E$i',
            borneDebut: i,
            borneFin: i + 1,
          ),
      ],
      periodes: const [],
    );

    test('cadre la plage avec une époque de marge de chaque côté', () {
      expect(longue.cadrer(3, 4), (debut: 2.0, fin: 5.0));
    });

    test('la marge s’arrête aux bouts de la frise', () {
      expect(longue.cadrer(0, 0), (debut: 0.0, fin: 1.0));
      expect(longue.cadrer(0, 7), (debut: 0.0, fin: 7.0));
    });

    test('vue large au-delà de 6 époques visibles', () {
      expect(longue.vueLarge((debut: 0, fin: 5)), isFalse);
      expect(longue.vueLarge((debut: 0, fin: 6)), isTrue);
    });

    test('élargir déplace un seul bord, sans dépasser la frise', () {
      expect(
        longue.elargir((debut: 2, fin: 4), versLaFin: true, epoques: 1.5),
        (debut: 2.0, fin: 5.5),
      );
      expect(longue.elargir((debut: 2, fin: 4), versLaFin: false, epoques: 9), (
        debut: 0.0,
        fin: 4.0,
      ));
    });
  });
}
