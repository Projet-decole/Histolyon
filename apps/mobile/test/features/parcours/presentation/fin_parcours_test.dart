// La fin du parcours dans la vraie app (CAP-D3.9).

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/db/app_database.dart';

import '../app_reelle.dart';
import '../parcours_factices.dart';

const _reel = 'Des Terreaux à Fourvière, la ville qui recommence';
const _slugs = ['terreaux', 'bourse', 'jacobins'];

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase.pour(NativeDatabase.memory()));
  tearDown(() => db.close());

  /// Démarre, lit les étapes [lues] et la dernière, puis touche « Terminer ».
  Future<void> terminer(WidgetTester tester, Set<int> lues) async {
    await demarrer(tester);
    for (final i in {...lues, 2}) {
      suivi(tester).lire(_slugs[i]);
    }
    await tester.pumpAndSettle();
    await toucher(tester, find.text('Terminer la balade'));
  }

  testWidgets('tout lu : « Parcours achevé », tout est coché', (tester) async {
    await ouvrirApp(tester, db);
    await terminer(tester, {0, 1});

    expect(find.text('Parcours achevé'), findsOneWidget);
    expect(find.text('La ville qui recommence'), findsOneWidget);
    expect(find.text('3 histoires lues sur 3'), findsOneWidget);
    expect(find.text('Époque moderne'), findsOneWidget);
    expect(find.text('XIXe siècle'), findsNWidgets(2));
    expect(find.text('Tu sauras ce qu’il y avait avant.'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Lue')), findsNWidgets(3));
    // La durée compterait le temps où l'app est fermée (DEC-123).
    expect(find.textContaining('Durée'), findsNothing);
  });

  testWidgets('en partie : le compte est exact, sans aucun reproche', (
    tester,
  ) async {
    await ouvrirApp(tester, db);
    await terminer(tester, {});

    expect(find.text('Fin du parcours'), findsOneWidget);
    expect(find.text('1 histoire lue sur 3'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Lue')), findsOneWidget);
    // Les trois étapes restent là, avec leur époque : seule la lue est cochée.
    expect(find.text('XIXe siècle'), findsNWidgets(2));
    expect(find.text('Époque moderne'), findsOneWidget);
    for (final mot in ['incomplet', 'partiel', 'manqu', 'saut', 'échou']) {
      expect(find.textContaining(mot), findsNothing, reason: mot);
    }
  });

  testWidgets('sans conclusion rédigée, la zone est absente (CF4)', (
    tester,
  ) async {
    await ouvrirApp(tester, db, parcours: parcoursFactice(conclusion: null));
    await terminer(tester, {0, 1});
    expect(find.text('Tu sauras ce qu’il y avait avant.'), findsNothing);
  });

  testWidgets('au pied du dernier récit, « Terminer » ouvre la fin ; elle '
      'rouvre une histoire et reste là', (tester) async {
    await ouvrirApp(tester, db, reel: true, texte: 0.5);
    await demarrer(tester, titre: _reel);
    suivi(tester).aller(4);
    await tester.pumpAndSettle();
    await toucher(tester, find.text('Lire l’histoire'));
    expect(find.text('C’était la dernière étape.'), findsOneWidget);
    await toucher(tester, find.text('Terminer la balade'));
    expect(find.text('1 histoire lue sur 5'), findsOneWidget);

    await toucher(tester, find.text('La place des Terreaux'));
    expect(find.byType(NavigationBar), findsNothing);
    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(minutes: 5));
    // Relire une histoire depuis le bilan ne change pas le bilan.
    expect(find.text('1 histoire lue sur 5'), findsOneWidget);
  });

  testWidgets('la sortie mène à la carte ; la fiche propose « Recommencer » '
      'et rappelle la fin (CF6)', (tester) async {
    await ouvrirApp(tester, db);
    await terminer(tester, {0});
    await toucher(tester, find.text('Retour à la carte'));
    expect(onglet(tester), 0);
    expect(find.textContaining('Étape'), findsNothing);

    // Le rappel vient de l'historique : il survit à une fermeture de l'app.
    await ouvrirApp(tester, db);
    await toucher(tester, find.text('Parcours'));
    await toucher(tester, find.text('La ville qui recommence'));
    expect(find.text('Recommencer'), findsOneWidget);
    expect(find.textContaining('2 histoires lues sur 3'), findsOneWidget);
  });

  testWidgets('grand texte : rien ne déborde', (tester) async {
    await ouvrirApp(tester, db, texte: 2);
    await terminer(tester, {0, 1});
    expect(find.text('Parcours achevé'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
