import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/models/failure.dart';
import 'package:mobile/features/carte/domain/frise_epoques.dart';
import 'package:mobile/features/carte/domain/tuiles_carte.dart';
import 'package:mobile/features/carte/presentation/au_dessus_de_la_carte.dart';
import 'package:mobile/features/carte/presentation/carte_ecran.dart';
import 'package:mobile/features/carte/presentation/fond_carte.dart';
import 'package:mobile/features/carte/presentation/slider_epoques.dart';

const _frise = FriseEpoques(
  epoques: [
    EpoqueFrise(slug: 'a', libelle: 'Époque A', borneDebut: -50, borneFin: 10),
    EpoqueFrise(slug: 'b', libelle: 'Époque B', borneDebut: 10, borneFin: 20),
  ],
  periodes: [
    PeriodeFrise(slug: 'p', libelle: 'Période', epoques: ['a', 'b']),
  ],
);

const _attribution = '© OpenStreetMap contributors · Protomaps';

// Les tuiles sont en échec dans ces tests : MapLibre (vue native) ne
// s'instancie pas dans un test de widget, et l'écran doit tenir sans elles.
Future<void> _monter(
  WidgetTester tester, {
  Future<FriseEpoques> Function()? frise,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        friseProvider.overrideWith((ref) => (frise ?? () async => _frise)()),
        sourcesCarteProvider.overrideWith(
          (ref) => Future.error(const InconnueFailure('sans tuiles')),
        ),
      ],
      child: const MaterialApp(home: CarteEcran()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets("la carte remplace l'écran provisoire", (tester) async {
    await _monter(tester);

    expect(find.text('Carte — à venir'), findsNothing);
    expect(find.byType(FondCarte), findsOneWidget);
  });

  testWidgets('plein écran : pas de barre de titre (maquette)', (tester) async {
    await _monter(tester);

    expect(find.byType(AppBar), findsNothing);
    expect(
      tester.getRect(find.byType(FondCarte)),
      Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio,
    );
  });

  testWidgets('le slider flotte au-dessus de la carte', (tester) async {
    await _monter(tester);

    final carte = tester.getRect(find.byType(FondCarte));
    final slider = tester.getRect(find.byType(SliderEpoques));
    expect(carte.contains(slider.topLeft), isTrue);
    expect(carte.contains(slider.bottomRight - const Offset(1, 1)), isTrue);
  });

  testWidgets('le slider est au-dessus de la carte, aussi sur le web (#230)', (
    tester,
  ) async {
    await _monter(tester);

    expect(
      find.ancestor(
        of: find.byType(SliderEpoques),
        matching: find.byType(AuDessusDeLaCarte),
      ),
      findsOneWidget,
    );
  });

  testWidgets("CF4 : l'attribution OpenStreetMap/Protomaps est visible", (
    tester,
  ) async {
    await _monter(tester);

    expect(find.text(_attribution), findsOneWidget);
  });

  testWidgets(
    "CF4 : l'attribution reste visible quand les époques sont indisponibles",
    (tester) async {
      await _monter(
        tester,
        frise: () => Future.error(const InconnueFailure('sans frise')),
      );

      expect(find.text(_attribution), findsOneWidget);
    },
  );
}
