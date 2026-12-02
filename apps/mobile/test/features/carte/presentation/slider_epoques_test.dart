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

/// Écart horizontal entre deux époques voisines, mesuré sur la frise entière
/// (poignées sur A et C).
Future<double> _pas(WidgetTester tester) async =>
    (_poignee(tester, 1).dx - _poignee(tester, 0).dx).abs() / 2;

/// Un texte de l'étiquette des dates, sous le rail (la rangée de noms au-dessus
/// du rail peut afficher les mêmes époques).
Finder _dansLesDates(String texte, [String bloc = 'dates-plage']) =>
    find.descendant(
      of: find.byKey(Key(bloc)),
      matching: find.text(texte),
      matchRoot: true,
    );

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

    expect(_poignee(tester, 0).dx, lessThan(_poignee(tester, 1).dx));
    expect(_dansLesDates('50 av. J.-C.', 'dates-debut'), findsOneWidget);
    expect(_dansLesDates('30', 'dates-fin'), findsOneWidget);
    expect(_opaciteTitre(tester), 0);
  });

  testWidgets('une plage dans une période affiche son titre', (tester) async {
    await _monter(tester, plage: (depuis: 'a', jusqua: 'b'));

    expect(find.text('Période 1'), findsOneWidget);
    expect(_opaciteTitre(tester), 1);
    expect(_dansLesDates('50 av. J.-C.', 'dates-debut'), findsOneWidget);
    expect(_dansLesDates('20', 'dates-fin'), findsOneWidget);
  });

  testWidgets(
    'une seule époque : poignées superposées, un seul bloc de dates',
    (tester) async {
      await _monter(tester, plage: (depuis: 'c', jusqua: 'c'));

      expect(_poignee(tester, 0), _poignee(tester, 1));
      expect(_dansLesDates('20 – 30'), findsOneWidget);
      expect(find.text('Période 2'), findsOneWidget);
    },
  );

  testWidgets('à la relâche, la poignée se cale et la plage est partagée', (
    tester,
  ) async {
    final container = await _monter(tester);
    final pas = await _pas(tester);

    await tester.dragFrom(_poignee(tester, 1), Offset(-pas * 0.8, 0));
    await tester.pumpAndSettle();

    expect(container.read(plageEpoquesSelectionProvider), (
      depuis: 'a',
      jusqua: 'b',
    ));
  });

  testWidgets('une poignée passe par-dessus l’autre et les rôles s’échangent', (
    tester,
  ) async {
    final container = await _monter(tester);
    final pas = await _pas(tester);
    // Plage A–B : la poignée de fin recule d'une époque.
    await tester.dragFrom(_poignee(tester, 1), Offset(-pas, 0));
    await tester.pumpAndSettle();

    // « Depuis » part de A, dépasse « jusqu'à » (B) et continue jusqu'à C.
    await tester.dragFrom(_poignee(tester, 0), Offset(pas * 2, 0));
    await tester.pumpAndSettle();

    expect(container.read(plageEpoquesSelectionProvider), (
      depuis: 'b',
      jusqua: 'c',
    ));
  });

  testWidgets('pendant le geste, la plage partagée ne change pas', (
    tester,
  ) async {
    final container = await _monter(tester);
    final pas = await _pas(tester);

    final geste = await tester.startGesture(_poignee(tester, 0));
    await geste.moveBy(Offset(pas * 1.9, 0));
    await tester.pump();

    expect(container.read(plageEpoquesSelectionProvider), isNull);
    expect(_dansLesDates('20 – 30'), findsOneWidget);

    await geste.up();
    await tester.pumpAndSettle();
  });

  testWidgets('chaque poignée a sa date juste en dessous', (tester) async {
    await _monter(tester, plage: (depuis: 'b', jusqua: 'c'));

    // Chaque poignée est au-dessus de son bloc (centré dessous, ou décalé
    // pour rester dans la carte près d'un bord).
    final debut = tester.getRect(find.byKey(const Key('dates-debut')));
    final fin = tester.getRect(find.byKey(const Key('dates-fin')));
    final x0 = _poignee(tester, 0).dx;
    final x1 = _poignee(tester, 1).dx;
    expect(x0, inInclusiveRange(debut.left, debut.right));
    expect(x1, inInclusiveRange(fin.left, fin.right));
    expect(debut.right, lessThan(fin.left));
    expect(_dansLesDates('10', 'dates-debut'), findsOneWidget);
    expect(_dansLesDates('30', 'dates-fin'), findsOneWidget);
  });

  testWidgets('les dates de la frise, avant J.-C. compris', (tester) async {
    await _monter(tester);
    expect(_dansLesDates('50 av. J.-C.', 'dates-debut'), findsOneWidget);
    expect(_dansLesDates('30', 'dates-fin'), findsOneWidget);
  });

  testWidgets('les dates d’une seule époque', (tester) async {
    await _monter(tester, plage: (depuis: 'b', jusqua: 'b'));
    expect(find.text('10 – 20'), findsOneWidget);
  });

  testWidgets('chaque poignée s’annonce au lecteur d’écran', (tester) async {
    final semantique = tester.ensureSemantics();
    await _monter(tester, plage: (depuis: 'a', jusqua: 'b'));

    expect(
      find.bySemanticsLabel('Début de la plage : Époque A'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Fin de la plage : Époque B'), findsOneWidget);
    semantique.dispose();
  });

  testWidgets(
    'les noms sont tous au-dessus du rail, ceux de la plage en gras',
    (tester) async {
      await _monter(tester, plage: (depuis: 'b', jusqua: 'c'));

      Text nom(String texte) => tester.widget<Text>(
        find.descendant(
          of: find.byKey(const Key('etiquettes-frise')),
          matching: find.text(texte),
        ),
      );
      expect(nom('Époque B').style?.fontWeight, FontWeight.w700);
      expect(nom('Époque C').style?.fontWeight, FontWeight.w700);
      expect(nom('Époque A').style?.fontWeight, FontWeight.w400);
      // Même couleur pour tous : seule la graisse distingue la plage.
      expect(nom('Époque B').style?.color, nom('Époque A').style?.color);
      // Plus aucun nom d'époque sous le rail.
      expect(_dansLesDates('Époque B', 'dates-debut'), findsNothing);
    },
  );
}
