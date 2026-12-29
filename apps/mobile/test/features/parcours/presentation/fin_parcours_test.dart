// La fin du parcours dans la vraie app (CAP-D3.9).

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/app/bootstrap.dart';
import 'package:mobile/core/db/app_database.dart';
import 'package:mobile/core/db/app_database_provider.dart';
import 'package:mobile/core/models/failure.dart';
import 'package:mobile/features/parcours/data/parcours_embarque_repository.dart';
import 'package:mobile/features/parcours/domain/suivi_parcours.dart';

import '../parcours_factices.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase.pour(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<void> toucher(WidgetTester tester, Finder cible) async {
    await tester.ensureVisible(cible);
    await tester.pumpAndSettle();
    await tester.tap(cible);
    await tester.pumpAndSettle();
  }

  Future<void> ouvrirApp(
    WidgetTester tester, {
    double texte = 1,
    bool reel = false,
    String? conclusion = 'Tu sauras ce qu’il y avait avant.',
  }) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = texte;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          if (!reel)
            parcoursEmbarqueRepositoryProvider.overrideWithValue(
              RepositoryFactice(Ok(parcoursFactice(conclusion: conclusion))),
            ),
        ],
        child: const HistoLyonApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Démarre, marque [vues] comme vues, et saute la dernière si besoin.
  Future<void> terminer(WidgetTester tester, Set<int> vues) async {
    await toucher(tester, find.text('Parcours'));
    await toucher(tester, find.text('Démarrer ce parcours'));
    await toucher(tester, find.textContaining('Étape 1 sur'));
    final suivi = ProviderScope.containerOf(
      tester.element(find.byType(NavigationBar)),
    ).read(suiviParcoursProvider.notifier);
    for (final i in vues) {
      suivi.ouvrir(i);
      suivi.revenirDe(i);
      await tester.pumpAndSettle();
    }
    if (!vues.contains(2)) {
      suivi.revenirDe(2);
      await tester.pumpAndSettle();
    }
  }

  int onglet(WidgetTester tester) =>
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

  testWidgets('bilan complet : « Parcours achevé », tout est coché', (
    tester,
  ) async {
    await ouvrirApp(tester);
    await terminer(tester, {0, 1, 2});

    expect(find.text('Parcours achevé'), findsOneWidget);
    expect(find.text('La ville qui recommence'), findsOneWidget);
    expect(find.text('3 étapes vues sur 3'), findsOneWidget);
    expect(find.text('Moins d’une minute'), findsOneWidget);
    expect(find.text('Époque moderne'), findsOneWidget);
    expect(find.text('XIXe siècle'), findsOneWidget);
    expect(find.text('Tu sauras ce qu’il y avait avant.'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Vue')), findsNWidgets(3));
    // La barre du parcours a disparu.
    expect(find.byTooltip('Abandonner'), findsNothing);
  });

  testWidgets('bilan partiel : le compte est exact, sans aucun reproche', (
    tester,
  ) async {
    await ouvrirApp(tester);
    await terminer(tester, {0});

    expect(find.text('Fin du parcours'), findsOneWidget);
    expect(find.text('Parcours achevé'), findsNothing);
    expect(find.text('1 étape vue sur 3'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Vue')), findsOneWidget);
    // Seules les époques des étapes vues ont été traversées.
    expect(find.text('Époque moderne'), findsOneWidget);
    expect(find.text('XIXe siècle'), findsNothing);
    for (final mot in ['incomplet', 'partiel', 'manqu', 'Sautée', 'échou']) {
      expect(find.textContaining(mot), findsNothing, reason: mot);
    }
  });

  testWidgets('tout sauté : 0 étape vue, pas d’époque, la conclusion reste', (
    tester,
  ) async {
    await ouvrirApp(tester);
    await terminer(tester, {});
    expect(find.text('0 étape vue sur 3'), findsOneWidget);
    expect(find.text('Époques traversées'), findsNothing);
    expect(find.text('Tu sauras ce qu’il y avait avant.'), findsOneWidget);
  });

  testWidgets('sans conclusion rédigée, la zone est absente (CF4)', (
    tester,
  ) async {
    await ouvrirApp(tester, conclusion: null);
    await terminer(tester, {0, 1, 2});
    expect(find.text('Le mot de la fin'), findsNothing);
  });

  testWidgets('sauter la dernière étape ouvre la fin en un geste (CF1)', (
    tester,
  ) async {
    await ouvrirApp(tester);
    await toucher(tester, find.text('Parcours'));
    await toucher(tester, find.text('Démarrer ce parcours'));
    await toucher(tester, find.textContaining('Étape 1 sur 3 ·'));
    for (var i = 0; i < 3; i++) {
      await toucher(tester, find.text('Sauter cette étape'));
    }
    expect(find.text('Fin du parcours'), findsOneWidget);
  });

  testWidgets('au retour du dernier récit, la fin s’ouvre (CF1) ; elle '
      'rouvre un pin et reste là', (tester) async {
    // Petit texte : la police de test, très large, fait déborder la pastille
    // « Patrimoine vivant et traditions » de la fiche du pin.
    await ouvrirApp(tester, reel: true, texte: 0.5);
    await toucher(tester, find.text('Parcours'));
    await toucher(tester, find.text('Démarrer ce parcours'));
    await toucher(tester, find.textContaining('Étape 1 sur 5 ·'));
    await toucher(tester, find.text('Fourvière, le 8 décembre'));
    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    expect(find.text('1 étape vue sur 5'), findsOneWidget);

    await toucher(tester, find.text('La place des Terreaux'));
    expect(find.byType(NavigationBar), findsNothing);
    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    // Rouvrir un pin depuis le bilan ne change pas le bilan.
    expect(find.text('1 étape vue sur 5'), findsOneWidget);
    await tester.pump(const Duration(minutes: 5));
    expect(find.text('1 étape vue sur 5'), findsOneWidget);
  });

  testWidgets('la sortie mène à la fiche : « Recommencer » et le rappel de '
      'la fin (CF6)', (tester) async {
    await ouvrirApp(tester);
    await terminer(tester, {0, 1});
    await toucher(tester, find.text('Revenir au parcours'));
    expect(find.text('Recommencer'), findsOneWidget);
    expect(find.textContaining('2 étapes vues sur 3'), findsOneWidget);

    // Le rappel vient de l'historique : il survit à une fermeture de l'app.
    await ouvrirApp(tester);
    await toucher(tester, find.text('Parcours'));
    expect(find.text('Recommencer'), findsOneWidget);
    expect(find.textContaining('2 étapes vues sur 3'), findsOneWidget);
  });

  testWidgets('un bouton ramène à la carte', (tester) async {
    await ouvrirApp(tester);
    await terminer(tester, {0});
    await toucher(tester, find.text('Retour à la carte'));
    expect(onglet(tester), 0);
  });

  testWidgets('grand texte : rien ne déborde', (tester) async {
    await ouvrirApp(tester, texte: 2);
    await terminer(tester, {0, 1, 2});
    expect(find.text('Parcours achevé'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
