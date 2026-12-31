import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/features/carte/domain/pins_visibles.dart';
import 'package:mobile/features/carte/presentation/apercu_pin.dart';
import 'package:mobile/features/carte/presentation/panneau_apercu.dart';

const _pin = PinCarte(
  slug: 'cour-des-voraces',
  titre: 'La Cour des Voraces',
  categorie: 'Architecture',
  categorieSlug: 'architecture',
  epoques: ['xixe_siecle'],
  epoqueLibelles: ['XIXe siècle'],
  teaser: 'Tu pousses la porte, place Colbert.',
  lat: 45.7706,
  lon: 4.8298,
);

class _Suivi {
  int fermetures = 0;
  final deplies = <String>[];
}

Widget _ecran(PinCarte? pin, _Suivi suivi) => ProviderScope(
  child: MaterialApp(
    home: Scaffold(
      body: Stack(
        children: [
          PanneauApercu(
            pin: pin,
            onFermer: () => suivi.fermetures++,
            onDeplier: (p) async => suivi.deplies.add(p.slug),
          ),
        ],
      ),
    ),
  ),
);

void main() {
  testWidgets("un pin courant fait monter l'aperçu", (tester) async {
    final suivi = _Suivi();
    await tester.pumpWidget(_ecran(_pin, suivi));
    await tester.pumpAndSettle();

    expect(find.byType(ApercuPin), findsOneWidget);
    expect(find.text('La Cour des Voraces').hitTestable(), findsOneWidget);
  });

  testWidgets("R5 : tirer l'aperçu vers le bas le ferme", (tester) async {
    final suivi = _Suivi();
    await tester.pumpWidget(_ecran(_pin, suivi));
    await tester.pumpAndSettle();

    await tester.fling(
      find.text('La Cour des Voraces'),
      const Offset(0, 300),
      1500,
    );
    await tester.pumpAndSettle();

    expect(suivi.fermetures, 1);
  });

  testWidgets('tirer vers le haut déplie le récit (vue développée)', (
    tester,
  ) async {
    final suivi = _Suivi();
    await tester.pumpWidget(_ecran(_pin, suivi));
    await tester.pumpAndSettle();

    await tester.fling(
      find.text('La Cour des Voraces'),
      const Offset(0, -400),
      1500,
    );
    await tester.pumpAndSettle();

    expect(suivi.deplies, ['cour-des-voraces']);
    expect(suivi.fermetures, 0);

    // Sous la consultation, le panneau reprend sa hauteur d'aperçu.
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('La Cour des Voraces').hitTestable(), findsOneWidget);
  });

  testWidgets('un petit geste revient à l’aperçu, sans rien ouvrir', (
    tester,
  ) async {
    final suivi = _Suivi();
    await tester.pumpWidget(_ecran(_pin, suivi));
    await tester.pumpAndSettle();

    await tester.drag(find.text('La Cour des Voraces'), const Offset(0, -20));
    await tester.pumpAndSettle();

    expect(suivi.deplies, isEmpty);
    expect(suivi.fermetures, 0);
    expect(find.text('La Cour des Voraces').hitTestable(), findsOneWidget);
  });

  testWidgets("sans pin courant, l'aperçu descend puis disparaît", (
    tester,
  ) async {
    final suivi = _Suivi();
    await tester.pumpWidget(_ecran(_pin, suivi));
    await tester.pumpAndSettle();

    await tester.pumpWidget(_ecran(null, suivi));
    await tester.pumpAndSettle();

    expect(find.byType(ApercuPin), findsNothing);
  });

  testWidgets("R6 : un autre pin met l'aperçu à jour sans le fermer", (
    tester,
  ) async {
    final suivi = _Suivi();
    await tester.pumpWidget(_ecran(_pin, suivi));
    await tester.pumpAndSettle();

    const autre = PinCarte(
      slug: 'fourviere',
      titre: 'Fourvière',
      categorie: 'Architecture',
      categorieSlug: 'architecture',
      epoques: ['xixe_siecle'],
      lat: 45.76,
      lon: 4.82,
    );
    await tester.pumpWidget(_ecran(autre, suivi));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();

    expect(find.text('Fourvière').hitTestable(), findsOneWidget);
    expect(suivi.fermetures, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    "à mi-dépliement, le titre reste au-dessus de la catégorie, sans la croiser",
    (tester) async {
      final suivi = _Suivi();
      await tester.pumpWidget(_ecran(_pin, suivi));
      await tester.pumpAndSettle();

      final geste = await tester.startGesture(
        tester.getCenter(find.text('La Cour des Voraces')),
      );
      for (var i = 0; i < 10; i++) {
        await geste.moveBy(const Offset(0, -20));
        await tester.pump();
      }

      // Pendant le geste, le titre et la catégorie visibles sont ceux de
      // l'en-tête partagé, dessiné par-dessus l'aperçu (les derniers).
      final titre = find.text('La Cour des Voraces').last;
      final categorie = find.text('Architecture · XIXe siècle').last;
      expect(
        tester.getRect(titre).bottom,
        lessThanOrEqualTo(tester.getRect(categorie).top),
      );
      await geste.up();
      await tester.pumpAndSettle();
    },
  );

  testWidgets('#204 : la fiche s’ouvre dès que le panneau touche le haut', (
    tester,
  ) async {
    final suivi = _Suivi();
    await tester.pumpWidget(_ecran(_pin, suivi));
    await tester.pumpAndSettle();

    await tester.fling(
      find.text('La Cour des Voraces'),
      const Offset(0, -400),
      1500,
    );
    // Sans attendre que tout s'immobilise : 300 ms suffisent.
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(suivi.deplies, ['cour-des-voraces']);
    await tester.pumpAndSettle();
  });

  testWidgets(
    "#211 : la carte se voile derrière l'aperçu, sans bloquer le toucher",
    (tester) async {
      final suivi = _Suivi();
      await tester.pumpWidget(_ecran(_pin, suivi));
      await tester.pumpAndSettle();

      final voile = tester.widget<ColoredBox>(
        find.byKey(const Key('voile-apercu')),
      );
      expect(voile.color.a, closeTo(TOK_OPACITY_BACKDROP_M6, 0.01));
      expect(
        find.ancestor(
          of: find.byKey(const Key('voile-apercu')),
          matching: find.byWidgetPredicate(
            (w) => w is IgnorePointer && w.ignoring,
          ),
        ),
        findsOneWidget,
      );

      await tester.pumpWidget(_ecran(null, suivi));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('voile-apercu')), findsNothing);
    },
  );
}
