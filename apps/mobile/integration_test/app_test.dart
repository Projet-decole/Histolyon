// Test d'acceptation de la première tranche (#137, jalon J2) : sur un vrai
// téléphone, avec le contenu embarqué et la vraie carte MapLibre, il rejoue
// le scénario du follow-up 3. Ouvrir l'app, changer d'époque au slider,
// toucher un pin, lire sa fiche.
//
// Lancer (téléphone Android branché, depuis apps/mobile) :
//   flutter test integration_test --dart-define-from-file=../../env/local.json
//
// Les tests de widget (test/) ne peuvent pas jouer ce scénario : la carte est
// une vue native, absente du harnais de test, donc aucun pin n'y est posé.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mobile/app/bootstrap.dart';
import 'package:mobile/features/carte/presentation/pastille_cluster.dart';
import 'package:mobile/features/carte/presentation/pastille_pin.dart';
import 'package:mobile/features/carte/presentation/slider_epoques.dart';
import 'package:mobile/features/pins/presentation/pins_ecran.dart';

/// La carte et le récit qui s'écrit animent en continu : `pumpAndSettle`
/// n'aboutirait jamais. On avance l'horloge par pas jusqu'à voir l'élément.
Future<void> _attendre(
  WidgetTester tester,
  Finder cible, {
  bool present = true,
  Duration delai = const Duration(seconds: 20),
}) async {
  final fin = DateTime.now().add(delai);
  while (DateTime.now().isBefore(fin)) {
    await tester.pump(const Duration(milliseconds: 200));
    if (cible.evaluate().isNotEmpty == present) return;
  }
  fail(
    '${present ? 'Introuvable' : 'Toujours là'} '
    'après ${delai.inSeconds} s : $cible',
  );
}

Future<void> _patienter(WidgetTester tester, Duration duree) async {
  final fin = DateTime.now().add(duree);
  while (DateTime.now().isBefore(fin)) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Tout le texte affiché par le slider : titre de période et dates de la
/// plage. Il change quand l'époque change.
String _texteSlider(WidgetTester tester) => tester
    .widgetList<Text>(
      find.descendant(
        of: find.byType(SliderEpoques),
        matching: find.byType(Text),
      ),
    )
    .map((t) => t.data ?? '')
    .join(' | ');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    "J2 : ouvrir l'app, changer d'époque, toucher un pin, lire sa fiche",
    (tester) async {
      await tester.pumpWidget(const ProviderScope(child: HistoLyonApp()));

      // 1. L'app s'ouvre sur la carte, avec le slider et des pins posés.
      await _attendre(tester, find.byType(NavigationBar));
      await _attendre(tester, find.byType(SliderEpoques));
      final unPin = find.byWidgetPredicate(
        (w) => w is PastillePin || w is PastilleCluster,
      );
      await _attendre(tester, unPin);

      // 2. Changer d'époque : la poignée de fin glisse vers la gauche, le
      // slider affiche une autre plage ; elle revient ensuite à sa place.
      final avant = _texteSlider(tester);
      final rail = tester.getRect(find.byType(SliderEpoques));
      final decalage = Offset(-rail.width * 0.4, 0);
      await tester.timedDrag(
        find.byKey(const Key('poignee-1')),
        decalage,
        const Duration(milliseconds: 600),
      );
      await _patienter(tester, const Duration(seconds: 1));
      expect(
        _texteSlider(tester),
        isNot(avant),
        reason: "le slider doit afficher l'époque choisie",
      );
      await tester.timedDrag(
        find.byKey(const Key('poignee-1')),
        -decalage,
        const Duration(milliseconds: 600),
      );
      await _patienter(tester, const Duration(seconds: 1));

      // 3. Toucher un pin. Les pins proches sont regroupés (DEC-114) : on
      // touche les groupes jusqu'à ce qu'un pin seul apparaisse.
      await _attendre(tester, unPin);
      for (
        var i = 0;
        i < 5 && find.byType(PastillePin).evaluate().isEmpty;
        i++
      ) {
        await tester.tap(find.byType(PastilleCluster).first);
        await _patienter(tester, const Duration(seconds: 1));
      }
      await tester.tap(find.byType(PastillePin).first);

      // 4. Son aperçu s'ouvre, puis « Voir le récit » déplie sa fiche.
      await _attendre(tester, find.text('Voir le récit'));
      // L'aperçu monte sur un ressort : on le laisse se poser avant de
      // toucher, comme le ferait quelqu'un.
      await _patienter(tester, const Duration(milliseconds: 1500));
      await tester.tap(find.text('Voir le récit'));
      await _attendre(tester, find.byType(PinEcran));
      await _attendre(tester, find.text('Chargement'), present: false);
      expect(find.text('Erreur de chargement'), findsNothing);
    },
  );
}
