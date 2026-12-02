import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/session/session_providers.dart';
import 'package:mobile/features/carte/domain/frise_epoques.dart';
import 'package:mobile/features/carte/presentation/slider_epoques.dart';

const _frise = FriseEpoques(
  epoques: [
    EpoqueFrise(slug: 'a', libelle: 'Époque A', borneDebut: -50, borneFin: 10),
    EpoqueFrise(slug: 'b', libelle: 'Époque B', borneDebut: 10, borneFin: 20),
    EpoqueFrise(slug: 'c', libelle: 'Époque C', borneDebut: 20, borneFin: 30),
  ],
  periodes: [
    PeriodeFrise(slug: 'p1', libelle: 'Période 1', epoques: ['a', 'b']),
    PeriodeFrise(slug: 'p2', libelle: 'Période 2', epoques: ['c']),
  ],
);

Future<ProviderContainer> _monter(
  WidgetTester tester, {
  PlageEpoques? plage,
}) async {
  final container = ProviderContainer();
  addTearDown(container.dispose);
  if (plage != null) {
    container.read(plageEpoquesSelectionProvider.notifier).definir(plage);
  }
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(
        home: Scaffold(body: SliderEpoques(frise: _frise)),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

double _opaciteTitre(WidgetTester tester) => tester
    .widget<AnimatedOpacity>(
      find.ancestor(
        of: find.byKey(const Key('titre-periode')),
        matching: find.byType(AnimatedOpacity),
      ),
    )
    .opacity;

void main() {
  testWidgets('au lancement, toute la frise, sans titre de période', (
    tester,
  ) async {
    await _monter(tester);

    final slider = tester.widget<RangeSlider>(find.byType(RangeSlider));
    expect(slider.values, const RangeValues(0, 2));
    expect(find.text('Époque A – Époque C'), findsOneWidget);
    expect(_opaciteTitre(tester), 0);
  });

  testWidgets('une plage dans une période affiche son titre', (tester) async {
    await _monter(tester, plage: (depuis: 'a', jusqua: 'b'));

    expect(find.text('Période 1'), findsOneWidget);
    expect(_opaciteTitre(tester), 1);
    expect(find.text('Époque A – Époque B'), findsOneWidget);
  });

  testWidgets('une seule époque : un seul libellé', (tester) async {
    await _monter(tester, plage: (depuis: 'c', jusqua: 'c'));

    expect(find.text('Époque C'), findsOneWidget);
    expect(find.text('Période 2'), findsOneWidget);
  });

  testWidgets('à la relâche, les poignées se calent et la plage est partagée', (
    tester,
  ) async {
    final container = await _monter(tester);

    final slider = tester.widget<RangeSlider>(find.byType(RangeSlider));
    slider.onChanged!(const RangeValues(0.8, 1.6));
    slider.onChangeEnd!(const RangeValues(0.8, 1.6));
    await tester.pumpAndSettle();

    expect(container.read(plageEpoquesSelectionProvider), (
      depuis: 'b',
      jusqua: 'c',
    ));
    expect(
      tester.widget<RangeSlider>(find.byType(RangeSlider)).values,
      const RangeValues(1, 2),
    );
  });

  testWidgets('pendant le geste, la plage partagée ne change pas', (
    tester,
  ) async {
    final container = await _monter(tester);

    tester.widget<RangeSlider>(find.byType(RangeSlider)).onChanged!(
      const RangeValues(1.9, 2),
    );
    await tester.pump();

    expect(container.read(plageEpoquesSelectionProvider), isNull);
    expect(find.text('Époque C'), findsOneWidget);
  });

  testWidgets('les dates de la frise, avant J.-C. compris', (tester) async {
    await _monter(tester);
    expect(find.text('50 av. J.-C. – 30'), findsOneWidget);
  });

  testWidgets('les dates d’une seule époque', (tester) async {
    await _monter(tester, plage: (depuis: 'b', jusqua: 'b'));
    expect(find.text('10 – 20'), findsOneWidget);
  });
}
