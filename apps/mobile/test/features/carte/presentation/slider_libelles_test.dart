// Libellés de la frise lisibles à toute taille de police (#187).

import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/features/carte/domain/frise_epoques.dart';
import 'package:mobile/features/carte/presentation/slider_epoques.dart';

// La vraie frise : six périodes aux noms longs, dont deux très courtes.
const _frise = FriseEpoques(
  epoques: [
    EpoqueFrise(
      slug: 'pre',
      libelle: 'Préhistoire',
      borneDebut: -5000,
      borneFin: -680,
    ),
    EpoqueFrise(
      slug: 'ant',
      libelle: 'Antiquité',
      borneDebut: -680,
      borneFin: 476,
    ),
    EpoqueFrise(
      slug: 'hma',
      libelle: 'Haut Moyen Âge',
      borneDebut: 476,
      borneFin: 987,
    ),
    EpoqueFrise(
      slug: 'mac',
      libelle: 'Moyen Âge classique',
      borneDebut: 987,
      borneFin: 1328,
    ),
    EpoqueFrise(
      slug: 'bma',
      libelle: 'Bas Moyen Âge',
      borneDebut: 1328,
      borneFin: 1492,
    ),
    EpoqueFrise(
      slug: 'mod',
      libelle: 'Époque moderne',
      borneDebut: 1492,
      borneFin: 1789,
    ),
    EpoqueFrise(
      slug: 'rev',
      libelle: 'Révolution et Ier Empire',
      borneDebut: 1789,
      borneFin: 1815,
    ),
    EpoqueFrise(
      slug: 'xix',
      libelle: 'XIXe siècle',
      borneDebut: 1815,
      borneFin: 1914,
    ),
    EpoqueFrise(
      slug: 'gm',
      libelle: 'Guerres mondiales',
      borneDebut: 1914,
      borneFin: 1945,
    ),
    EpoqueFrise(
      slug: 'xx',
      libelle: 'XXe siècle',
      borneDebut: 1945,
      borneFin: 2000,
    ),
    EpoqueFrise(
      slug: 'xxi',
      libelle: 'XXIe siècle',
      borneDebut: 2000,
      borneFin: 2027,
    ),
  ],
  periodes: [
    PeriodeFrise(slug: 'p0', libelle: 'Préhistoire', epoques: ['pre']),
    PeriodeFrise(slug: 'p1', libelle: 'Antiquité', epoques: ['ant']),
    PeriodeFrise(
      slug: 'p2',
      libelle: 'Moyen Âge',
      epoques: ['hma', 'mac', 'bma'],
    ),
    PeriodeFrise(slug: 'p3', libelle: 'Époque moderne', epoques: ['mod']),
    PeriodeFrise(
      slug: 'p4',
      libelle: 'Révolution et XIXe siècle',
      epoques: ['rev', 'xix'],
    ),
    PeriodeFrise(
      slug: 'p5',
      libelle: 'XXe et XXIe siècles',
      epoques: ['gm', 'xx', 'xxi'],
    ),
  ],
);

void main() {
  for (final echelle in [1.0, 1.3, 1.6]) {
    testWidgets(
      'police ×$echelle : les libellés restent dans le cadre, bien séparés',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.75;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(echelle)),
                child: Scaffold(
                  body: Align(
                    alignment: Alignment.bottomCenter,
                    child: SliderEpoques(frise: _frise),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final cadre = tester.getRect(find.byKey(const Key('etiquettes-frise')));
        final libelles = [
          for (final e in tester.elementList(
            find.descendant(
              of: find.byKey(const Key('etiquettes-frise')),
              matching: find.byType(Text),
            ),
          ))
            tester.getRect(find.byElementPredicate((x) => x == e)),
        ]..sort((a, b) => a.left.compareTo(b.left));

        expect(libelles, isNotEmpty);
        for (final r in libelles) {
          expect(r.left, greaterThanOrEqualTo(cadre.left - 0.5));
          expect(r.right, lessThanOrEqualTo(cadre.right + 0.5));
        }
        for (var i = 1; i < libelles.length; i++) {
          expect(
            libelles[i].left - libelles[i - 1].right,
            greaterThanOrEqualTo(TOK_SPACE_LG - 0.5),
          );
        }
      },
    );
  }
}
