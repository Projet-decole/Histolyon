// Le parcours pas à pas dans la vraie app (routeur, coquille, onglets), avec
// un parcours factice et une base en mémoire.

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/app/bootstrap.dart';
import 'package:mobile/core/db/app_database.dart';
import 'package:mobile/core/db/app_database_provider.dart';
import 'package:mobile/core/models/failure.dart';
import 'package:mobile/features/parcours/data/parcours_embarque_repository.dart';

import '../parcours_factices.dart';

void main() {
  Future<void> toucher(WidgetTester tester, Finder cible) async {
    await tester.ensureVisible(cible);
    await tester.pumpAndSettle();
    await tester.tap(cible);
    await tester.pumpAndSettle();
  }

  /// [reel] : le parcours du contenu embarqué, dont les pins s'ouvrent.
  Future<void> ouvrirApp(
    WidgetTester tester, {
    double texte = 1,
    bool reel = false,
  }) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = texte;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final db = AppDatabase.pour(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          if (!reel)
            parcoursEmbarqueRepositoryProvider.overrideWithValue(
              RepositoryFactice(Ok(parcoursFactice())),
            ),
        ],
        child: const HistoLyonApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> demarrer(WidgetTester tester) async {
    await toucher(tester, find.text('Parcours'));
    await toucher(tester, find.text('Démarrer ce parcours'));
  }

  final barre = find.byTooltip('Abandonner');

  /// 0 : Carte, 1 : Parcours, 2 : Profil.
  int onglet(WidgetTester tester) =>
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

  Future<void> ouvrirEnCours(WidgetTester tester) =>
      toucher(tester, find.textContaining('Étape 1 sur 3 ·'));

  testWidgets('un seul toucher lance le parcours : la carte, et la barre '
      '« Étape 1 sur Y » (CAP-D3.4 CF1, CF3, CF5)', (tester) async {
    await ouvrirApp(tester);
    expect(barre, findsNothing);
    await demarrer(tester);

    expect(onglet(tester), 0);
    expect(
      find.text('Étape 1 sur 3 · La place des Terreaux').hitTestable(),
      findsOneWidget,
    );
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('la barre suit sur chaque onglet et ramène au parcours (CF6)', (
    tester,
  ) async {
    await ouvrirApp(tester);
    await demarrer(tester);
    await toucher(tester, find.text('Profil').last);
    expect(barre.hitTestable(), findsOneWidget);

    await ouvrirEnCours(tester);
    expect(find.text('Étape 1 sur 3'), findsOneWidget);
    expect(find.text('Tout commence au ras du sol.'), findsOneWidget);
    // L'écran du parcours dit déjà tout : pas de barre en double.
    expect(barre, findsNothing);
  });

  testWidgets('étape suivante et précédente, bornées aux deux bouts', (
    tester,
  ) async {
    await ouvrirApp(tester);
    await demarrer(tester);
    await ouvrirEnCours(tester);
    ButtonStyleButton bouton(String t) => tester.widget(
      find.ancestor(
        of: find.text(t),
        matching: find.bySubtype<ButtonStyleButton>(),
      ),
    );

    expect(bouton('Étape précédente').enabled, isFalse);
    await toucher(tester, find.text('Étape suivante'));
    expect(find.text('Étape 2 sur 3'), findsOneWidget);
    expect(find.text('Sautée'), findsOneWidget);
    await toucher(tester, find.text('Étape suivante'));
    expect(bouton('Étape suivante').enabled, isFalse);
    await toucher(tester, find.text('Étape précédente'));
    expect(find.text('Étape 2 sur 3'), findsOneWidget);
  });

  testWidgets('ouvrir une étape la marque vue ; au retour, la suivante est '
      'courante (CF2)', (tester) async {
    await ouvrirApp(tester, reel: true);
    await demarrer(tester);
    await toucher(tester, find.textContaining('Étape 1 sur 5 ·'));
    await toucher(tester, find.text('Voir le récit'));
    // La fiche du pin, en plein écran.
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('La place des Terreaux'), findsOneWidget);

    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    expect(find.text('Étape 2 sur 5'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Vue')), findsOneWidget);
  });

  testWidgets('sauter toutes les étapes mène à la fin, sans jugement', (
    tester,
  ) async {
    await ouvrirApp(tester);
    await demarrer(tester);
    await ouvrirEnCours(tester);
    for (var i = 0; i < 3; i++) {
      await toucher(tester, find.text('Sauter cette étape'));
    }
    expect(find.text('Recommencer'), findsOneWidget);
    expect(barre, findsNothing);
  });

  testWidgets('abandonner demande confirmation ; annuler ne change rien '
      '(CF5)', (tester) async {
    await ouvrirApp(tester);
    await demarrer(tester);
    await toucher(tester, barre);
    expect(find.text('Abandonner ce parcours\u00A0?'), findsOneWidget);
    // Toucher à côté ne ferme pas le dialogue.
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('Abandonner ce parcours\u00A0?'), findsOneWidget);

    await toucher(tester, find.text('Annuler'));
    expect(barre, findsOneWidget);

    await toucher(tester, barre);
    await toucher(tester, find.widgetWithText(FilledButton, 'Abandonner'));
    expect(barre, findsNothing);
    expect(find.text('Parcours abandonné.'), findsOneWidget);
    // On reste sur la carte.
    expect(onglet(tester), 0);
  });

  testWidgets('abandonner depuis la carte quand l’écran du parcours est resté '
      'ouvert dans son onglet ne change pas d’onglet', (tester) async {
    await ouvrirApp(tester);
    await demarrer(tester);
    await ouvrirEnCours(tester);
    await toucher(tester, find.text('Carte'));
    await toucher(tester, barre);
    await toucher(tester, find.widgetWithText(FilledButton, 'Abandonner'));
    expect(onglet(tester), 0);

    await toucher(tester, find.text('Parcours'));
    expect(find.text('Recommencer'), findsOneWidget);
  });

  testWidgets('abandonner depuis l’écran du parcours ramène à la fiche', (
    tester,
  ) async {
    await ouvrirApp(tester);
    await demarrer(tester);
    await ouvrirEnCours(tester);
    await toucher(tester, find.text('Abandonner'));
    await toucher(tester, find.widgetWithText(FilledButton, 'Abandonner'));
    expect(onglet(tester), 1);
    expect(find.text('Étape 1 sur 3'), findsNothing);
    expect(find.text('Recommencer'), findsOneWidget);
  });

  testWidgets('le retour ramène à la fiche, où l’action est « Reprendre »', (
    tester,
  ) async {
    await ouvrirApp(tester);
    await demarrer(tester);
    await ouvrirEnCours(tester);
    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    await toucher(tester, find.text('Reprendre'));
    expect(find.text('Étape 1 sur 3'), findsOneWidget);
  });

  testWidgets('grand texte : rien ne déborde', (tester) async {
    await ouvrirApp(tester, texte: 2);
    await toucher(tester, find.text('Parcours'));
    await toucher(tester, find.text('Démarrer ce parcours'));
    await ouvrirEnCours(tester);
    expect(tester.takeException(), isNull);
  });
}
