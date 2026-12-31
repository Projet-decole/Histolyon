// L'onglet Parcours : la liste (CAP-D3.2, DEC-123).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:drift/native.dart';
import 'package:mobile/core/db/app_database.dart';
import 'package:mobile/core/db/app_database_provider.dart';
import 'package:mobile/core/models/failure.dart';
import 'package:mobile/features/parcours/data/parcours_embarque_repository.dart';
import 'package:mobile/features/parcours/presentation/parcours_ecran.dart';

import '../app_reelle.dart';
import '../parcours_factices.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase.pour(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<RepositoryFactice> afficher(
    WidgetTester tester,
    Result<List<Parcours>> resultat,
  ) async {
    final repository = RepositoryFactice(resultat);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          parcoursEmbarqueRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(home: ParcoursEcran()),
      ),
    );
    await tester.pumpAndSettle();
    return repository;
  }

  testWidgets('une carte par parcours : titre, durée, distance, étapes', (
    tester,
  ) async {
    await afficher(tester, Ok([parcoursFactice()]));
    expect(find.text('La ville qui recommence'), findsOneWidget);
    expect(find.text('40 min · 2,6 km · 3 étapes'), findsOneWidget);
    expect(find.textContaining('En cours'), findsNothing);
  });

  testWidgets('sans durée ni distance, elles sont absentes', (tester) async {
    await afficher(
      tester,
      Ok([parcoursFactice(dureeMinutes: null, distanceMetres: null)]),
    );
    expect(find.text('3 étapes'), findsOneWidget);
  });

  testWidgets('aucun parcours : un message', (tester) async {
    await afficher(tester, const Ok([]));
    expect(find.text('Aucun parcours pour l’instant.'), findsOneWidget);
  });

  testWidgets('contenu illisible : « Réessayer »', (tester) async {
    final repository = await afficher(
      tester,
      const Err(InconnueFailure('illisible')),
    );
    repository.resultat = Ok([parcoursFactice()]);
    await toucher(tester, find.text('Réessayer'));
    expect(find.text('La ville qui recommence'), findsOneWidget);
  });

  testWidgets('la carte ouvre la fiche ; en cours, elle dit où l’on en est', (
    tester,
  ) async {
    await ouvrirApp(tester, db);
    await demarrer(tester);
    await toucher(tester, find.text('Parcours'));
    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    expect(find.text('En cours, étape 1 sur 3'), findsOneWidget);
  });
}
