// Zoom de la frise du slider (#187, CAP-D1.2 R12, R13).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/session/session_providers.dart';
import 'package:mobile/features/carte/domain/frise_epoques.dart';
import 'package:mobile/features/carte/presentation/slider_epoques.dart';

final _frise = FriseEpoques(
  epoques: [
    for (var i = 0; i < 8; i++)
      EpoqueFrise(
        slug: 'e$i',
        libelle: 'Époque $i',
        borneDebut: i * 100,
        borneFin: i * 100 + 100,
      ),
  ],
  periodes: const [
    PeriodeFrise(
      slug: 'p1',
      libelle: 'Période 1',
      epoques: ['e0', 'e1', 'e2', 'e3'],
    ),
    PeriodeFrise(
      slug: 'p2',
      libelle: 'Période 2',
      epoques: ['e4', 'e5', 'e6', 'e7'],
    ),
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
      child: MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: SliderEpoques(frise: _frise),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

Offset _poignee(WidgetTester tester, int i) =>
    tester.getCenter(find.byKey(Key('poignee-$i')));

Finder _etiquette(String texte) => find.descendant(
  of: find.byKey(const Key('etiquettes-frise')),
  matching: find.text(texte),
);

void main() {
  testWidgets('au repos, la frise cadre la plage avec une époque de marge', (
    tester,
  ) async {
    await _monter(tester, plage: (depuis: 'e3', jusqua: 'e3'));

    // Vue de E2 à E4 : la poignée est au milieu du rail.
    final centre = tester.getCenter(find.byKey(const Key('rail-frise'))).dx;
    expect(_poignee(tester, 0).dx, moreOrLessEquals(centre, epsilon: 1));
    expect(_etiquette('Époque 2'), findsOneWidget);
    expect(_etiquette('Époque 4'), findsOneWidget);
    expect(_etiquette('Époque 5'), findsNothing);
  });

  testWidgets('vue large : les noms des périodes', (tester) async {
    await _monter(tester);

    expect(_etiquette('Période 1'), findsOneWidget);
    expect(_etiquette('Période 2'), findsOneWidget);
    expect(_etiquette('Époque 3'), findsNothing);
  });

  testWidgets('tenue au bord, la poignée élargit la frise de ce côté', (
    tester,
  ) async {
    final container = await _monter(
      tester,
      plage: (depuis: 'e3', jusqua: 'e3'),
    );
    final rail = tester.getRect(find.byKey(const Key('rail-frise')));

    final geste = await tester.startGesture(_poignee(tester, 1));
    await geste.moveTo(Offset(rail.right, _poignee(tester, 1).dy));
    await tester.pump();
    final gauche = _poignee(tester, 0).dx;
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    // L'autre poignée n'a pas quitté la vue, et la plage s'étend au-delà de
    // l'ancien bord (E4).
    expect(_poignee(tester, 0).dx, greaterThanOrEqualTo(rail.left));
    expect(_poignee(tester, 0).dx, lessThanOrEqualTo(gauche));
    await geste.up();
    await tester.pumpAndSettle();

    final plage = container.read(plageEpoquesSelectionProvider)!;
    expect(plage.depuis, 'e3');
    expect(int.parse(plage.jusqua.substring(1)), greaterThan(4));
  });

  testWidgets(
    'ramenée au milieu, la poignée resserre la frise pendant le geste',
    (tester) async {
      final container = await _monter(
        tester,
        plage: (depuis: 'e3', jusqua: 'e3'),
      );
      final rail = tester.getRect(find.byKey(const Key('rail-frise')));

      // Élargir d'abord, poignée de fin tenue au bord droit.
      final geste = await tester.startGesture(_poignee(tester, 1));
      await geste.moveTo(Offset(rail.right, _poignee(tester, 1).dy));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      final elargie = _poignee(tester, 0).dx;

      // Puis la ramener au milieu : la frise se resserre avant la relâche, si
      // bien que la poignée de début (E3) s'éloigne du bord gauche.
      await geste.moveTo(Offset(rail.center.dx, _poignee(tester, 1).dy));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(_poignee(tester, 0).dx, greaterThan(elargie + 1));
      expect(container.read(plageEpoquesSelectionProvider), (
        depuis: 'e3',
        jusqua: 'e3',
      ));

      await geste.up();
      await tester.pumpAndSettle();
    },
  );
}
