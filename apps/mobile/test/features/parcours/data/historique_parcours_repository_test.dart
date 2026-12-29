import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/db/app_database.dart';
import 'package:mobile/core/models/failure.dart';
import 'package:mobile/features/parcours/data/historique_parcours_repository.dart';

void main() {
  late AppDatabase db;
  late HistoriqueParcoursRepository historique;
  var heure = DateTime.utc(2026, 12, 29, 10);

  setUp(() {
    db = AppDatabase.pour(NativeDatabase.memory());
    heure = DateTime.utc(2026, 12, 29, 10);
    historique = HistoriqueParcoursRepository(db, heure: () => heure);
  });
  tearDown(() => db.close());

  Future<FinPrecedente?> derniereFin([String id = 'par1']) async =>
      switch (await historique.derniereFin(id)) {
        Ok(:final value) => value,
        Err(:final failure) => throw StateError('$failure'),
      };

  test('jamais terminé : aucune fin, même commencé', () async {
    expect(await derniereFin(), isNull);
    await historique.parcoursCommence('par1');
    await historique.etapeVue('p1');
    expect(await derniereFin(), isNull);
  });

  test('la fin compte les étapes vues de ce passage, à sa date', () async {
    await historique.parcoursCommence('par1');
    await historique.etapeVue('p1');
    await historique.etapeVue('p3');
    heure = DateTime.utc(2026, 12, 29, 12);
    await historique.parcoursTermine('par1');

    final fin = await derniereFin();
    expect(fin!.etapesVues, 2);
    expect(fin.date, DateTime.utc(2026, 12, 29, 12).toLocal());
    expect(await derniereFin('par2'), isNull);
  });

  test('après deux passages, la dernière fin seule compte ; un nouveau '
      'départ sans fin ne l’efface pas', () async {
    await historique.parcoursCommence('par1');
    await historique.etapeVue('p1');
    await historique.etapeVue('p2');
    await historique.parcoursTermine('par1');
    await historique.parcoursCommence('par1');
    await historique.etapeVue('p1');
    await historique.parcoursTermine('par1');
    await historique.parcoursCommence('par1');
    await historique.etapeVue('p2');
    await historique.etapeVue('p3');

    expect((await derniereFin())!.etapesVues, 1);
  });

  test('un passage abandonné ne compte pas dans la fin suivante', () async {
    await historique.parcoursCommence('par1');
    await historique.etapeVue('p1');
    await historique.parcoursCommence('par1');
    await historique.parcoursTermine('par1');
    expect((await derniereFin())!.etapesVues, 0);
  });

  test('une fin demandée juste après son écriture est à jour', () async {
    final ecriture = historique.parcoursTermine('par1');
    expect(await derniereFin(), isNotNull);
    await ecriture;
  });
}
