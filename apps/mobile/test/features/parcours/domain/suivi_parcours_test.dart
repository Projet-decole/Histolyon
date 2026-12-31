import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/db/app_database.dart';
import 'package:mobile/core/db/app_database_provider.dart';
import 'package:mobile/core/models/failure.dart';
import 'package:mobile/core/session/session_providers.dart';
import 'package:mobile/features/parcours/data/parcours_embarque_repository.dart';
import 'package:mobile/features/parcours/domain/suivi_parcours.dart';

import '../parcours_factices.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  ProviderContainer ouvrir({Parcours? parcours}) => ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      parcoursEmbarqueRepositoryProvider.overrideWithValue(
        RepositoryFactice(Ok([parcours ?? parcoursFactice()])),
      ),
    ],
  );

  setUp(() {
    db = AppDatabase.pour(NativeDatabase.memory());
    container = ouvrir();
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  SuiviParcours suivi() => container.read(suiviParcoursProvider.notifier);
  EtatParcours etat() => container.read(suiviParcoursProvider);
  Progression progression() => (etat() as EnCours).progression;
  PlageEpoques? plage() => container.read(plageEpoquesSelectionProvider);

  Future<List<(String, String)>> historique() async {
    await pumpEventQueue();
    final lignes = await db.select(db.historiqueVisite).get();
    return [for (final l in lignes) (l.typeEvenement, l.cibleId)];
  }

  /// Ferme l'app et la rouvre sur la même base.
  Future<void> rouvrir({Parcours? parcours}) async {
    await pumpEventQueue();
    container.dispose();
    container = ouvrir(parcours: parcours);
    etat();
    await pumpEventQueue(times: 200);
  }

  test('démarrer : étape 1, session et historique à jour', () async {
    expect(etat(), isA<JamaisCommence>());
    suivi().demarrer(parcoursFactice());

    expect(progression().courante, 0);
    expect(await historique(), [('parcours_engage', 'par1')]);
    // La session survit sans aucun écran qui l'écoute.
    expect(container.read(parcoursActifProvider), 'par1');
    expect(container.read(etapeCouranteProvider), 0);
  });

  test('lire marque l’étape lue, d’où qu’on l’ouvre, et la rend courante '
      '(DEC-123)', () async {
    suivi().demarrer(parcoursFactice());
    suivi().lire('bourse');
    expect(progression().courante, 1);
    expect(progression().lues, {1});
    expect(container.read(etapeCouranteProvider), 1);
    expect(await historique(), [
      ('parcours_engage', 'par1'),
      ('etape_visitee', 'p2'),
    ]);
  });

  test('relire n’écrit rien de plus ; un autre lieu ne compte pas', () async {
    suivi().demarrer(parcoursFactice());
    suivi()
      ..lire('terreaux')
      ..lire('terreaux')
      ..lire('cour-des-voraces');
    expect(progression().lues, {0});
    expect(progression().courante, 0);
    expect(await historique(), hasLength(2));
  });

  test('« Continuer » mène à la suivante, sans la marquer lue', () {
    suivi().demarrer(parcoursFactice());
    suivi().lire('terreaux');
    suivi().continuer();
    expect(progression().courante, 1);
    expect(progression().lues, {0});
  });

  test('aller à la dernière étape, ou la lire, ne termine rien', () {
    suivi().demarrer(parcoursFactice());
    suivi().aller(2);
    expect(progression().courante, 2);
    suivi().lire('jacobins');
    expect(etat(), isA<EnCours>());
  });

  test('« Terminer » sur la dernière : seules les lues comptent', () async {
    suivi().demarrer(parcoursFactice());
    suivi().lire('terreaux');
    suivi().aller(2);
    suivi().lire('jacobins');
    suivi().continuer();

    expect((etat() as Termine).lues, {0, 2});
    expect(container.read(parcoursActifProvider), isNull);
    expect(container.read(etapeCouranteProvider), isNull);
    expect((await historique()).last, ('parcours_termine', 'par1'));
  });

  test('arrêter vide la session, puis on repart à 1', () async {
    suivi().demarrer(parcoursFactice());
    suivi().lire('terreaux');
    suivi().arreter();
    expect(etat(), isA<Abandonne>());
    expect(container.read(parcoursActifProvider), isNull);
    expect(
      (await historique()).map((e) => e.$1),
      isNot(contains('parcours_termine')),
    );

    suivi().demarrer(parcoursFactice());
    expect(progression().courante, 0);
    expect(progression().lues, isEmpty);
  });

  test('hors parcours, les gestes sont sans effet', () {
    suivi()
      ..aller(1)
      ..lire('terreaux')
      ..continuer()
      ..arreter();
    expect(etat(), isA<JamaisCommence>());
  });

  test('une base indisponible n’empêche pas de suivre le parcours', () async {
    await db.close();
    suivi().demarrer(parcoursFactice());
    suivi().lire('terreaux');
    await pumpEventQueue();
    expect(progression().lues, {0});
  });

  group('le slider suit l’étape (CAP-D3.5 R10)', () {
    test('il se place sur l’époque de l’étape, à chaque changement', () {
      suivi().demarrer(parcoursFactice());
      expect(plage(), (depuis: 'epoque_moderne', jusqua: 'epoque_moderne'));
      suivi().aller(1);
      expect(plage(), (depuis: 'xixe_siecle', jusqua: 'xixe_siecle'));
    });

    test('un geste de l’utilisateur prime jusqu’à l’étape suivante', () {
      const large = (depuis: 'antiquite', jusqua: 'xxe_siecle');
      suivi().demarrer(parcoursFactice());
      container.read(plageEpoquesSelectionProvider.notifier).definir(large);
      suivi().lire('terreaux');
      expect(plage(), large);
      suivi().continuer();
      expect(plage(), (depuis: 'xixe_siecle', jusqua: 'xixe_siecle'));
    });

    test('à la fin et à l’arrêt, la plage d’avant revient', () {
      const avant = (depuis: 'antiquite', jusqua: 'renaissance');
      final selection = container.read(plageEpoquesSelectionProvider.notifier)
        ..definir(avant);
      suivi().demarrer(parcoursFactice());
      suivi().arreter();
      expect(plage(), avant);

      selection.definir(null);
      suivi().demarrer(parcoursFactice());
      suivi().aller(2);
      suivi().continuer();
      expect(plage(), isNull);
    });
  });

  group('reprise après fermeture de l’app (DEC-123)', () {
    test('même étape, mêmes lectures, sans nouvel événement', () async {
      suivi().demarrer(parcoursFactice());
      suivi().lire('terreaux');
      suivi().continuer();
      final avant = await historique();
      await rouvrir();

      expect(progression().courante, 1);
      expect(progression().lues, {0});
      expect(container.read(parcoursActifProvider), 'par1');
      expect(container.read(etapeCouranteProvider), 1);
      expect(plage(), (depuis: 'xixe_siecle', jusqua: 'xixe_siecle'));
      expect(await historique(), avant);
    });

    test('un parcours arrêté ou terminé ne revient pas', () async {
      suivi().demarrer(parcoursFactice());
      suivi().arreter();
      await rouvrir();
      expect(etat(), isA<JamaisCommence>());

      suivi().demarrer(parcoursFactice());
      suivi().aller(2);
      suivi().continuer();
      await rouvrir();
      expect(etat(), isA<JamaisCommence>());
    });

    test('une étape ajoutée entre-temps ne décale rien', () async {
      suivi().demarrer(parcoursFactice());
      suivi().lire('bourse');
      final p = parcoursFactice();
      await rouvrir(
        parcours: parcoursFactice(
          etapes: [
            p.etapes[0],
            etapeFactice(position: 2, slug: 'nouvelle'),
            p.etapes[1],
            p.etapes[2],
          ],
        ),
      );
      expect(progression().courante, 2);
      expect(progression().lues, {2});
    });

    test('un parcours disparu du contenu est oublié', () async {
      suivi().demarrer(parcoursFactice());
      await rouvrir(parcours: parcoursFactice(id: 'autre'));
      expect(etat(), isA<JamaisCommence>());
    });

    test('démarrer avant la fin de la relecture l’emporte', () async {
      suivi().demarrer(parcoursFactice());
      suivi().lire('jacobins');
      await pumpEventQueue();
      container.dispose();
      container = ouvrir();
      suivi().demarrer(parcoursFactice());
      await pumpEventQueue(times: 200);
      expect(progression().courante, 0);
      expect(progression().lues, isEmpty);
    });
  });
}
