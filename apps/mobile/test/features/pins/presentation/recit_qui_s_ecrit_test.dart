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

  testWidgets('un toucher affiche tout le récit', (tester) async {
    final fins = await _monter(tester);
    await tester.pump(const Duration(milliseconds: 50));

    await tester.tap(find.byType(RecitQuiSEcrit));
    await tester.pump();

    for (final p in _paragraphes) {
      expect(find.text(p), findsOneWidget);
    }
    expect(fins, ['fin']);
  });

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
}
