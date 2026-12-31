// La vraie app (routeur, coquille, onglets) pour les tests du parcours, avec
// une base en mémoire. La carte MapLibre, vue native, n'y est pas dessinée.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/app/bootstrap.dart';
import 'package:mobile/core/db/app_database.dart';
import 'package:mobile/core/db/app_database_provider.dart';
import 'package:mobile/core/models/failure.dart';
import 'package:mobile/features/parcours/data/parcours_embarque_repository.dart';
import 'package:mobile/features/parcours/domain/suivi_parcours.dart';

import 'parcours_factices.dart';

/// [reel] : le parcours du contenu embarqué, dont les récits s'ouvrent.
Future<void> ouvrirApp(
  WidgetTester tester,
  AppDatabase db, {
  double texte = 1,
  Size ecran = const Size(390, 1200),
  bool reel = false,
  Parcours? parcours,
}) async {
  tester.view.physicalSize = ecran;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = texte;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    ProviderScope(
      // Une nouvelle clé : rouvrir l'app repart d'une session vide.
      key: UniqueKey(),
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        if (!reel)
          parcoursEmbarqueRepositoryProvider.overrideWithValue(
            RepositoryFactice(Ok([parcours ?? parcoursFactice()])),
          ),
      ],
      child: const HistoLyonApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> toucher(WidgetTester tester, Finder cible) async {
  await tester.ensureVisible(cible);
  await tester.pumpAndSettle();
  await tester.tap(cible);
  await tester.pumpAndSettle();
}

/// De l'onglet Parcours à la carte : la liste, la fiche, « Démarrer ».
Future<void> demarrer(
  WidgetTester tester, {
  String titre = 'La ville qui recommence',
}) async {
  await toucher(tester, find.text('Parcours'));
  await toucher(tester, find.text(titre));
  await toucher(tester, find.text('Démarrer ce parcours'));
}

/// 0 : Carte, 1 : Parcours, 2 : Profil.
int onglet(WidgetTester tester) =>
    tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

ProviderContainer conteneur(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(HistoLyonApp)));

SuiviParcours suivi(WidgetTester tester) =>
    conteneur(tester).read(suiviParcoursProvider.notifier);
