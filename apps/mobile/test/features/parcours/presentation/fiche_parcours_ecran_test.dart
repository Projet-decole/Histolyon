import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:mobile/app/theme.dart';
import 'package:mobile/core/db/app_database.dart';
import 'package:mobile/core/db/app_database_provider.dart';
import 'package:mobile/core/models/failure.dart';
import 'package:mobile/core/router/route_names.dart';
import 'package:mobile/features/parcours/data/parcours_embarque_repository.dart';
import 'package:mobile/features/parcours/presentation/parcours_ecran.dart';
import 'package:mobile/features/parcours/presentation/parcours_routes.dart';

import '../parcours_factices.dart';

void main() {
  Future<RepositoryFactice> afficher(
    WidgetTester tester, {
    Result<List<Parcours>>? resultat,
    Size ecran = const Size(390, 844),
    double texte = 1,
  }) async {
    tester.view.physicalSize = ecran;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = RepositoryFactice(resultat ?? Ok([parcoursFactice()]));
    final db = AppDatabase.pour(NativeDatabase.memory());
    addTearDown(db.close);
    final routeur = GoRouter(
      initialLocation: '/parcours/fiche/parcours-fictif',
      routes: [
        ...parcoursRoutes,
        GoRoute(
          path: RouteNames.cartePath,
          name: RouteNames.carte,
          builder: (_, _) => const Scaffold(body: Text('La carte')),
        ),
        GoRoute(
          path: RouteNames.pinPath,
          name: RouteNames.pin,
          builder: (context, etat) => Scaffold(
            body: TextButton(
              onPressed: () => context.pop(),
              child: Text('Fiche du pin ${etat.pathParameters['slug']}'),
            ),
          ),
        ),
      ],
    );
    addTearDown(routeur.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          parcoursEmbarqueRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp.router(
          theme: construireTheme(),
          routerConfig: routeur,
          builder: (context, enfant) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(texte)),
            child: enfant!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return repository;
  }

  Future<void> toucher(WidgetTester tester, Finder cible) async {
    // La liste ne construit que ce qui est proche de l'écran.
    if (cible.evaluate().isEmpty) {
      await tester.scrollUntilVisible(cible, 200);
    }
    await tester.ensureVisible(cible);
    await tester.pumpAndSettle();
    await tester.tap(cible);
    await tester.pumpAndSettle();
  }

  testWidgets('titre, teaser, durée, distance, étapes et époques (CF2)', (
    tester,
  ) async {
    await afficher(tester);

    for (final texte in [
      'La ville qui recommence',
      'À Lyon, un lieu a rarement une seule vie.',
      '40 min · 2,6 km · 3 étapes',
      'Époque moderne',
    ]) {
      expect(find.text(texte), findsOneWidget, reason: texte);
    }
    // L'action est visible sans défiler (R7).
    expect(find.text('Démarrer ce parcours').hitTestable(), findsOneWidget);
  });

  testWidgets('un long teaser se déplie ; les étapes restent en vue', (
    tester,
  ) async {
    final long = 'Un fossé devient une place. ' * 20;
    await afficher(tester, resultat: Ok([parcoursFactice(teaser: long)]));
    expect(find.text('La place des Terreaux').hitTestable(), findsOneWidget);
    final avant = tester.getSize(find.text(long)).height;

    await toucher(tester, find.text('Lire la suite'));
    expect(tester.getSize(find.text(long)).height, greaterThan(avant));
    expect(find.text('Lire la suite'), findsNothing);
  });

  testWidgets('« Officiel » n’est pas affiché tant que le public ne propose '
      'rien (R3, DEC-124)', (tester) async {
    await afficher(tester);
    expect(find.textContaining('Officiel'), findsNothing);
    expect(find.textContaining('signée'), findsNothing);
  });

  testWidgets('les étapes sont dans l’ordre, avec leur époque (R5)', (
    tester,
  ) async {
    await afficher(tester, ecran: const Size(390, 1600));
    double haut(String t) => tester.getTopLeft(find.text(t)).dy;

    expect(
      haut('La place des Terreaux'),
      lessThan(haut('Le palais de la Bourse')),
    );
    expect(
      haut('Le palais de la Bourse'),
      lessThan(haut('La fontaine des Jacobins')),
    );
    expect(find.text('Époque moderne'), findsOneWidget);
    expect(find.text('XIXe siècle'), findsNWidgets(2));
  });

  testWidgets('toucher une étape ouvre son aperçu dans la fiche, puis le '
      'récit ; le retour revient à la fiche (CF3)', (tester) async {
    await afficher(tester);
    expect(find.text('Sous tes pieds, un fossé.'), findsNothing);

    await toucher(tester, find.text('La place des Terreaux'));
    expect(find.text('Sous tes pieds, un fossé.'), findsOneWidget);
    expect(find.text('Tout commence au ras du sol.'), findsOneWidget);

    await toucher(tester, find.text('Lire l’histoire'));
    expect(find.text('Fiche du pin terreaux'), findsOneWidget);
    await tester.tap(find.text('Fiche du pin terreaux'));
    await tester.pumpAndSettle();
    expect(find.text('Sous tes pieds, un fossé.'), findsOneWidget);
  });

  testWidgets('un seul aperçu à la fois ; un second toucher le referme', (
    tester,
  ) async {
    await afficher(tester);
    await toucher(tester, find.text('La place des Terreaux'));
    await toucher(tester, find.text('Le palais de la Bourse'));
    expect(find.text('Sous tes pieds, un fossé.'), findsNothing);
    expect(find.text('Cent soixante-douze fenêtres.'), findsOneWidget);

    await toucher(tester, find.text('Le palais de la Bourse'));
    expect(find.text('Cent soixante-douze fenêtres.'), findsNothing);
  });

  testWidgets('l’aperçu de la dernière étape remonte à l’écran', (
    tester,
  ) async {
    await afficher(tester);
    await toucher(tester, find.text('La fontaine des Jacobins'));
    expect(find.text('Lire l’histoire').hitTestable(), findsOneWidget);
  });

  testWidgets('« Démarrer ce parcours » bascule sur la carte (CF4)', (
    tester,
  ) async {
    await afficher(tester);
    await toucher(tester, find.text('Démarrer ce parcours'));
    expect(find.text('La carte'), findsOneWidget);
  });

  testWidgets('sans durée ni distance, elles sont absentes', (tester) async {
    await afficher(
      tester,
      resultat: Ok([parcoursFactice(dureeMinutes: null, distanceMetres: null)]),
    );
    expect(find.text('3 étapes'), findsOneWidget);
  });

  testWidgets('contenu illisible : message et « Réessayer »', (tester) async {
    final repository = await afficher(
      tester,
      resultat: const Err(InconnueFailure('illisible')),
    );
    expect(find.text('Erreur de chargement'), findsOneWidget);

    repository.resultat = Ok([parcoursFactice()]);
    await toucher(tester, find.text('Réessayer'));
    expect(find.text('La ville qui recommence'), findsOneWidget);
    expect(repository.appels, 2);
  });

  testWidgets('la carte du trajet ouvre la fiche (R3)', (tester) async {
    await afficher(tester);
    expect(find.bySemanticsLabel('Carte du trajet, 3 étapes'), findsOneWidget);
  });

  testWidgets('le retour ramène à la liste (R10)', (tester) async {
    await afficher(tester);
    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    expect(find.byType(ParcoursEcran), findsOneWidget);
  });

  testWidgets('grand texte sur petit écran : rien ne déborde', (tester) async {
    await afficher(tester, ecran: const Size(320, 640), texte: 2);
    await tester.scrollUntilVisible(find.text('La place des Terreaux'), 200);
    await toucher(tester, find.text('La place des Terreaux'));
    expect(tester.takeException(), isNull);
  });
}
