import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/features/pins/presentation/recit_qui_s_ecrit.dart';

const _paragraphes = [
  'Tu pousses la porte, place Colbert, et tu te retrouves dans une cour.',
  'Au XIXe siècle, ce quartier vivait de la soie.',
];

String get _texte => _paragraphes.join(' ');

Future<List<String>> _monter(
  WidgetTester tester, {
  bool mouvementReduit = false,
}) async {
  final fins = <String>[];
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: mouvementReduit),
        child: Scaffold(
          body: RecitQuiSEcrit(
            paragraphes: _paragraphes,
            style: TOK_TYPO_BODY_LG,
            onTermine: () => fins.add('fin'),
          ),
        ),
      ),
    ),
  );
  return fins;
}

/// Nombre de caractères visibles (non transparents) dans le récit.
int _visibles(WidgetTester tester) {
  var n = 0;
  for (final rt in tester.widgetList<RichText>(
    find.descendant(
      of: find.byType(RecitQuiSEcrit),
      matching: find.byType(RichText),
    ),
  )) {
    rt.text.visitChildren((span) {
      if (span is TextSpan && span.text != null) {
        final a = span.style?.color?.a;
        if (a == null || a > 0) n += span.text!.length;
      }
      return true;
    });
    final racine = rt.text;
    if (racine is TextSpan && racine.text != null) {
      final a = racine.style?.color?.a;
      if (a == null || a > 0) n += racine.text!.length;
    }
  }
  return n;
}

/// Opacités des lettres pas encore tapées (vide : tout est écrit).
List<double> _opacitesDuReste(WidgetTester tester) {
  final opacites = <double>[];
  for (final rt in tester.widgetList<RichText>(
    find.descendant(
      of: find.byType(RecitQuiSEcrit),
      matching: find.byType(RichText),
    ),
  )) {
    rt.text.visitChildren((span) {
      final a = span.style?.color?.a;
      if (span is TextSpan && span.text != null && a != null && a < 1) {
        opacites.add(a);
      }
      return true;
    });
  }
  return opacites;
}

void main() {
  testWidgets("le récit s'écrit peu à peu, puis en entier", (tester) async {
    final fins = await _monter(tester);
    await tester.pump(const Duration(milliseconds: 100));

    final debut = _visibles(tester);
    expect(debut, greaterThan(0));
    expect(debut, lessThan(_texte.replaceAll(' ', '').length));

    await tester.pumpAndSettle();
    for (final p in _paragraphes) {
      expect(find.text(p), findsOneWidget);
    }
    expect(fins, ['fin']);
  });

  testWidgets("la mise en page ne bouge pas pendant l'écriture", (
    tester,
  ) async {
    await _monter(tester);
    await tester.pump(const Duration(milliseconds: 50));
    final avant = tester.getSize(find.byType(RecitQuiSEcrit));

    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(RecitQuiSEcrit)), avant);
  });

  testWidgets('un toucher affiche tout le récit, en fondu (DEC-121)', (
    tester,
  ) async {
    final fins = await _monter(tester);
    await tester.pump(const Duration(milliseconds: 50));

    await tester.tap(find.byType(RecitQuiSEcrit));
    await tester.pump();
    await tester.pump(dureeRevelation ~/ 2);

    // À mi-chemin, le reste du texte est à demi visible : pas de saut.
    final opacites = _opacitesDuReste(tester);
    expect(opacites, isNotEmpty);
    expect(opacites.every((a) => a > 0 && a < 1), isTrue);
    expect(fins, isEmpty);

    await tester.pump(dureeRevelation);
    expect(_opacitesDuReste(tester), isEmpty);
    expect(fins, ['fin']);
  });

  testWidgets('toutAfficher() affiche tout le récit, en fondu', (tester) async {
    final cle = GlobalKey<RecitQuiSEcritState>();
    final fins = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RecitQuiSEcrit(
            key: cle,
            paragraphes: _paragraphes,
            style: TOK_TYPO_BODY_LG,
            onTermine: () => fins.add('fin'),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(cle.currentState!.enEcriture, isTrue);

    cle.currentState!.toutAfficher();
    await tester.pump();
    await tester.pump(dureeRevelation);
    await tester.pump(const Duration(milliseconds: 20));

    expect(fins, ['fin']);
    expect(cle.currentState!.enEcriture, isFalse);
  });

  testWidgets(
    'faire défiler la page pendant l’écriture affiche tout le récit (DEC-121)',
    (tester) async {
      final fins = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView(
              children: [
                RecitQuiSEcrit(
                  paragraphes: List.filled(8, _paragraphes.first),
                  style: TOK_TYPO_BODY_LG,
                  onTermine: () => fins.add('fin'),
                ),
                const SizedBox(height: 2000),
              ],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pump();
      await tester.pump(dureeRevelation);
      await tester.pump(const Duration(milliseconds: 20));

      // Bien avant la fin de l'écriture (plusieurs secondes).
      expect(fins, ['fin']);
    },
  );

  testWidgets("en mouvement réduit, le récit s'affiche d'un coup", (
    tester,
  ) async {
    await _monter(tester, mouvementReduit: true);
    await tester.pump();

    for (final p in _paragraphes) {
      expect(find.text(p), findsOneWidget);
    }
  });

  testWidgets('le lecteur d’écran lit le récit complet dès le début', (
    tester,
  ) async {
    await _monter(tester);
    await tester.pump(const Duration(milliseconds: 10));

    expect(find.bySemanticsLabel(RegExp('place Colbert')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('vivait de la soie')), findsOneWidget);
    await tester.pumpAndSettle();
  });

  group('#211 : plan de frappe', () {
    const texte = ['Une cour, un escalier. Puis la soie.', 'Fin du récit.'];
    final plan = planDeFrappe(texte);

    test('chaque lettre a son instant, dans l’ordre', () {
      expect(plan.length, texte.join().length);
      for (var i = 1; i < plan.length; i++) {
        expect(plan[i], greaterThanOrEqualTo(plan[i - 1]));
      }
    });

    test(
      'les lettres arrivent par groupes, pas une à une à intervalle fixe',
      () {
        final ecarts = {
          for (var i = 1; i < plan.length; i++) plan[i] - plan[i - 1],
        };
        expect(ecarts, contains(Duration.zero));
        expect(ecarts.length, greaterThan(3));
      },
    );

    test('une pause suit le point, plus longue que la virgule', () {
      final t = texte.join();
      Duration apres(String signe) {
        final i = t.indexOf(signe);
        return plan[i + 1] - plan[i];
      }

      expect(apres('.'), greaterThan(apres(',')));
      expect(apres(','), greaterThan(const Duration(milliseconds: 40)));
    });

    test('le même texte s’écrit toujours au même rythme', () {
      expect(planDeFrappe(texte), plan);
    });

    test('un long récit reste sous le plafond', () {
      final long = List.filled(
        12,
        'Une phrase assez longue, avec une virgule. ' * 4,
      );
      expect(planDeFrappe(long).last, lessThanOrEqualTo(dureeMaxRecit));
    });
  });

  testWidgets('pas de curseur : seules les lettres apparaissent', (
    tester,
  ) async {
    await _monter(tester);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('curseur-recit')), findsNothing);
    await tester.pumpAndSettle();
  });

  group('frappe rapide au rythme cassé', () {
    // Un long passage sans ponctuation : seules les frappes comptent.
    final mots = List.filled(80, 'soie').join(' ');
    final plan = planDeFrappe([mots]);
    final ecarts = [
      for (var i = 1; i < plan.length; i++)
        if (plan[i] != plan[i - 1]) plan[i] - plan[i - 1],
    ];

    test('quatre cents lettres s’écrivent en moins de 1,8 s', () {
      expect(plan.last, lessThan(const Duration(milliseconds: 1800)));
    });

    test('des rafales très rapides et des à-coups bien visibles', () {
      expect(
        ecarts.where((e) => e <= const Duration(milliseconds: 10)),
        isNotEmpty,
      );
      expect(
        ecarts.where((e) => e >= const Duration(milliseconds: 40)).length,
        greaterThan(ecarts.length ~/ 12),
      );
    });
  });
}
