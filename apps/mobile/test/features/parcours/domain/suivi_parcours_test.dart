import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/db/app_database.dart';
import 'package:mobile/core/db/app_database_provider.dart';
import 'package:mobile/core/session/session_providers.dart';
import 'package:mobile/features/parcours/domain/suivi_parcours.dart';

import '../parcours_factices.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    db = AppDatabase.pour(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  SuiviParcours suivi() => container.read(suiviParcoursProvider.notifier);
  EtatParcours etat() => container.read(suiviParcoursProvider);
  int courante() => (etat() as EnCours).progression.courante;

  /// Laisse passer les écritures et la destruction des providers inutilisés.
  Future<List<(String, String)>> historique() async {
    await pumpEventQueue();
    final lignes = await db.select(db.historiqueVisite).get();
    return [for (final l in lignes) (l.typeEvenement, l.cibleId)];
  }

  test('démarrer : étape 1, session et historique à jour', () async {
    expect(etat(), isA<JamaisCommence>());
    suivi().demarrer(parcoursFactice());

    expect(courante(), 0);
    expect(await historique(), [('parcours_engage', 'par1')]);
    // La session survit sans aucun écran qui l'écoute.
    expect(container.read(parcoursActifProvider), 'par1');
    expect(container.read(etapeCouranteProvider), 0);
  });

  test(
    'suivante et précédente changent l’étape sans rien marquer vu',
    () async {
      suivi()
        ..demarrer(parcoursFactice())
        ..suivante();
      expect(courante(), 1);
      expect(container.read(etapeCouranteProvider), 1);
      suivi().precedente();
      expect(courante(), 0);
      suivi().precedente();
      expect(courante(), 0);

      expect((etat() as EnCours).progression.vues, isEmpty);
      expect(await historique(), [('parcours_engage', 'par1')]);
    },
  );

  test('« Étape suivante » ne termine pas le parcours', () {
    suivi()
      ..demarrer(parcoursFactice())
      ..suivante()
      ..suivante()
      ..suivante();
    expect(courante(), 2);
  });

  test('ouvrir marque vu ; au retour, l’étape suivante est courante', () async {
    suivi().demarrer(parcoursFactice());
    expect(suivi().ouvrir(0), isTrue);
    expect(courante(), 0);
    suivi().revenirDe(0);
    expect(courante(), 1);
    expect(await historique(), [
      ('parcours_engage', 'par1'),
      ('etape_visitee', 'p1'),
    ]);
  });

  test('rouvrir une étape vue ne change rien', () async {
    suivi().demarrer(parcoursFactice());
    suivi().ouvrir(0);
    suivi().revenirDe(0);
    expect(suivi().ouvrir(0), isFalse);
    expect(courante(), 1);
    expect(await historique(), hasLength(2));
  });

  test('voir la dernière étape termine : seules les vues comptent', () async {
    suivi().demarrer(parcoursFactice());
    suivi().ouvrir(0);
    suivi().revenirDe(0);
    suivi().sauter();
    suivi().ouvrir(2);
    expect(etat(), isA<EnCours>());
    suivi().revenirDe(2);

    final fin = etat() as Termine;
    expect(fin.vues, {0, 2});
    expect(fin.duree.isNegative, isFalse);
    expect(container.read(parcoursActifProvider), isNull);
    expect(container.read(etapeCouranteProvider), isNull);
    expect(await historique(), [
      ('parcours_engage', 'par1'),
      ('etape_visitee', 'p1'),
      ('etape_visitee', 'p3'),
      ('parcours_termine', 'par1'),
    ]);
  });

  test('sauter la dernière étape termine aussi, même sans rien voir', () {
    suivi()
      ..demarrer(parcoursFactice())
      ..sauter()
      ..sauter()
      ..sauter();
    expect((etat() as Termine).vues, isEmpty);
  });

  test('abandonner vide la session, puis on peut recommencer à 1', () async {
    suivi().demarrer(parcoursFactice());
    suivi().ouvrir(0);
    suivi().revenirDe(0);
    suivi().abandonner();

    expect(etat(), isA<Abandonne>());
    expect(container.read(parcoursActifProvider), isNull);
    expect(
      (await historique()).map((e) => e.$1),
      isNot(contains('parcours_termine')),
    );

    suivi().demarrer(parcoursFactice());
    expect(courante(), 0);
    expect((etat() as EnCours).progression.vues, isEmpty);
  });

  test('hors parcours, les gestes sont sans effet', () {
    suivi()
      ..suivante()
      ..precedente()
      ..sauter()
      ..revenirDe(0)
      ..abandonner();
    expect(suivi().ouvrir(0), isFalse);
    expect(etat(), isA<JamaisCommence>());
  });

  test('une base indisponible n’empêche pas de suivre le parcours', () async {
    await db.close();
    suivi().demarrer(parcoursFactice());
    suivi().ouvrir(0);
    await pumpEventQueue();
    expect(courante(), 0);
    expect((etat() as EnCours).progression.vues, {0});
  });

  test('la dernière étape déjà vue, rouverte, mène encore à la fin', () {
    suivi()
      ..demarrer(parcoursFactice())
      ..ouvrir(2);
    // Le récit a été quitté sans revenir au parcours : il reste en cours.
    expect(etat(), isA<EnCours>());
    expect(suivi().ouvrir(2), isTrue);
    suivi().revenirDe(2);
    expect((etat() as Termine).vues, {2});
  });
}
