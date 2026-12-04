// Icônes de la charte (#135, ICONES.md) : trois tailles, couleur héritée,
// chaque icône du MVP embarquée.

import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/icones/icone.dart';

Future<void> _monter(WidgetTester tester, Widget icone, {Color? herite}) =>
    tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: IconTheme(
          data: IconThemeData(color: herite ?? TOK_COLOR_TEXTE_PRINCIPAL),
          child: Center(child: icone),
        ),
      ),
    );

void main() {
  for (final (taille, pixels) in [
    (TailleIcone.xs, 14.0),
    (TailleIcone.md, 20.0),
    (TailleIcone.lg, 24.0),
  ]) {
    testWidgets('taille ${taille.name} : $pixels px', (tester) async {
      await _monter(tester, IconeApp(Icone.catClassique, taille: taille));
      expect(tester.getSize(find.byType(IconeApp)), Size(pixels, pixels));
    });
  }

  testWidgets('la couleur est héritée du contexte', (tester) async {
    await _monter(
      tester,
      const IconeApp(Icone.uiSectionCarte),
      herite: TOK_COLOR_PRIMARY,
    );
    final svg = tester.widget<SvgPicture>(find.byType(SvgPicture));
    expect(
      svg.colorFilter,
      const ColorFilter.mode(TOK_COLOR_PRIMARY, BlendMode.srcIn),
    );
  });

  testWidgets('une couleur donnée l’emporte sur l’héritée', (tester) async {
    await _monter(
      tester,
      const IconeApp(Icone.uiSucces, couleur: TOK_COLOR_FONCTIONNEL_SUCCES),
    );
    final svg = tester.widget<SvgPicture>(find.byType(SvgPicture));
    expect(
      svg.colorFilter,
      const ColorFilter.mode(TOK_COLOR_FONCTIONNEL_SUCCES, BlendMode.srcIn),
    );
  });

  testWidgets('un libellé s’annonce au lecteur d’écran', (tester) async {
    final semantique = tester.ensureSemantics();
    await _monter(tester, const IconeApp(Icone.uiRetour, libelle: 'Retour'));
    expect(find.bySemanticsLabel('Retour'), findsOneWidget);
    semantique.dispose();
  });

  test('les catégories ont un dessin dédié en 14 px (R2)', () {
    expect(
      Icone.catLieuDisparu.cheminPour(TailleIcone.xs),
      isNot(Icone.catLieuDisparu.chemin),
    );
    expect(Icone.uiRetour.cheminPour(TailleIcone.xs), Icone.uiRetour.chemin);
  });

  group('chaque icône est embarquée', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final icone in Icone.values) {
      test(icone.name, () async {
        for (final taille in TailleIcone.values) {
          final svg = await rootBundle.loadString(icone.cheminPour(taille));
          expect(svg, contains('currentColor'));
        }
      });
    }
  });
}
