// Vivre le parcours sur la carte, dans la vraie app (CAP-D3.4, CAP-D3.5,
// DEC-123).

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/db/app_database.dart';
import 'package:mobile/core/carte_dessinee/lieu_en_ouverture.dart';
import 'package:mobile/core/session/session_providers.dart';
import 'package:mobile/core/trace/position_balade.dart';
import 'package:mobile/features/carte/domain/parcours_sur_carte.dart';
import 'package:mobile/features/carte/presentation/fond_carte.dart';
import 'package:mobile/features/carte/presentation/pastille_epoque.dart';
import 'package:mobile/features/carte/presentation/slider_epoques.dart';
import 'package:mobile/features/parcours/presentation/panneau_parcours.dart';

import '../app_reelle.dart';

const _reel = 'Des Terreaux à Fourvière, la ville qui recommence';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase.pour(NativeDatabase.memory()));
  tearDown(() => db.close());

  final poignee = find.byKey(const Key('poignee-parcours'));

  /// Ce que la carte reçoit à dessiner.
  ParcoursSurCarte? surCarte(WidgetTester tester) =>
      tester.widget<FondCarte>(find.byType(FondCarte)).parcours;

  testWidgets('démarrer : la carte, l’étape 1, une seule action', (
    tester,
  ) async {
    await ouvrirApp(tester, db);
    expect(find.byType(SliderEpoques), findsOneWidget);
    expect(surCarte(tester), isNull);
    await demarrer(tester);

    expect(onglet(tester), 0);
    expect(find.text('Étape 1 sur 3').hitTestable(), findsOneWidget);
    expect(find.text('La place des Terreaux').hitTestable(), findsOneWidget);
    expect(find.text('Tout commence au ras du sol.'), findsOneWidget);
    expect(find.text('Lire l’histoire').hitTestable(), findsOneWidget);
    for (final retire in [
      'Étape suivante',
      'Étape précédente',
      'Sauter cette étape',
    ]) {
      expect(find.text(retire), findsNothing, reason: retire);
    }
    // La carte dessine les trois étapes, et le slider s'est replié.
    expect(surCarte(tester)!.etapes.map((e) => e.slug), [
      'terreaux',
      'bourse',
      'jacobins',
    ]);
    expect(surCarte(tester)!.segments, hasLength(2));
    expect(find.byType(SliderEpoques), findsNothing);
    expect(find.text('Époque moderne').hitTestable(), findsOneWidget);
  });

  testWidgets('lire, revenir, continuer : rien n’avance sans un geste', (
    tester,
  ) async {
    await ouvrirApp(tester, db, reel: true, texte: 0.5);
    await demarrer(tester, titre: _reel);
    await toucher(tester, find.text('Lire l’histoire'));

    // Le récit rappelle l'étape et annonce la suite.
    expect(find.text('Étape 1 sur 5'), findsOneWidget);
    expect(find.text('La suite'), findsOneWidget);
    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();

    expect(find.text('Étape 1 sur 5').hitTestable(), findsOneWidget);
    expect(find.text('Lue'), findsOneWidget);
    expect(surCarte(tester)!.etapes.first.lue, isTrue);
    await toucher(tester, find.text('Continuer la balade'));
    expect(find.text('Étape 2 sur 5').hitTestable(), findsOneWidget);
    expect(surCarte(tester)!.courante, 1);
    expect(find.text('Lire l’histoire').hitTestable(), findsOneWidget);
  });

  testWidgets('« Continuer » au pied du récit ramène à la carte, à l’étape '
      'suivante', (tester) async {
    await ouvrirApp(tester, db, reel: true, texte: 0.5);
    await demarrer(tester, titre: _reel);
    await toucher(tester, find.text('Lire l’histoire'));
    await toucher(tester, find.text('Continuer la balade'));

    expect(onglet(tester), 0);
    expect(find.text('Étape 2 sur 5').hitTestable(), findsOneWidget);
  });

  testWidgets('un lieu hors du parcours ne montre ni étape ni suite', (
    tester,
  ) async {
    await ouvrirApp(tester, db, reel: true, texte: 0.5);
    await demarrer(tester, titre: _reel);
    conteneur(tester)
        .read(pinCourantProvider.notifier)
        .definir('cour-des-voraces');
    await tester.pumpAndSettle();
    expect(find.text('Ce lieu n’est pas dans votre parcours.'), findsOneWidget);

    await toucher(tester, find.text('Voir le récit'));
    expect(find.textContaining('Étape'), findsNothing);
    expect(find.text('Continuer la balade'), findsNothing);
  });

  testWidgets('la poignée montre les étapes ; en toucher une y va et replie', (
    tester,
  ) async {
    await ouvrirApp(tester, db);
    await demarrer(tester);
    expect(find.text('Arrêter la balade').hitTestable(), findsNothing);

    await tester.tap(poignee);
    await tester.pumpAndSettle();
    expect(find.text('Arrêter la balade').hitTestable(), findsOneWidget);
    await toucher(tester, find.text('La fontaine des Jacobins'));

    expect(find.text('Étape 3 sur 3').hitTestable(), findsOneWidget);
    expect(find.text('Arrêter la balade').hitTestable(), findsNothing);
    // La dernière étape, touchée, ne termine rien.
    expect(find.text('Lire l’histoire').hitTestable(), findsOneWidget);
  });

  testWidgets('pour un lecteur d’écran, la poignée est un bouton à part', (
    tester,
  ) async {
    await ouvrirApp(tester, db);
    await demarrer(tester);
    final noeud = tester.getSemantics(find.bySemanticsLabel('Voir les étapes'));
    expect(noeud.rect.height, lessThan(60));
  });

  testWidgets('le panneau suit le doigt, dans les deux sens', (tester) async {
    await ouvrirApp(tester, db);
    await demarrer(tester);
    final replie = tester.getSize(find.byType(PanneauParcours)).height;

    final geste = await tester.startGesture(tester.getCenter(poignee));
    await geste.moveBy(const Offset(0, -30));
    await geste.moveBy(const Offset(0, -60));
    await tester.pump();
    final pendant = tester.getSize(find.byType(PanneauParcours)).height;
    expect(pendant, greaterThan(replie));
    await geste.up();
    await tester.pumpAndSettle();
    // Lâché tôt et sans élan : il revient.
    expect(
      tester.getSize(find.byType(PanneauParcours)).height,
      closeTo(replie, 0.5),
    );

    await tester.fling(poignee, const Offset(0, -80), 1500);
    await tester.pumpAndSettle();
    expect(find.text('Arrêter la balade').hitTestable(), findsOneWidget);
    await tester.fling(poignee, const Offset(0, 80), 1500);
    await tester.pumpAndSettle();
    expect(find.text('Arrêter la balade').hitTestable(), findsNothing);
  });

  testWidgets('toucher une étape sur la carte y va', (tester) async {
    await ouvrirApp(tester, db);
    await demarrer(tester);
    tester.widget<FondCarte>(find.byType(FondCarte)).onEtape!(1);
    await tester.pumpAndSettle();
    expect(find.text('Étape 2 sur 3').hitTestable(), findsOneWidget);
    expect(find.text('XIXe siècle').hitTestable(), findsOneWidget);
  });

  testWidgets('en route, le panneau dit où l’on va ; l’action revient à '
      'l’arrivée (DEC-125)', (tester) async {
    await ouvrirApp(tester, db);
    await demarrer(tester);
    // La carte, absente des tests, ferait avancer cette position.
    final position = tester.widget<FondCarte>(find.byType(FondCarte)).position!;
    position.value = const PositionBalade.posee(0);

    // Depuis la liste, deux étapes plus loin.
    await tester.tap(poignee);
    await tester.pumpAndSettle();
    await toucher(tester, find.text('La fontaine des Jacobins'));
    expect(surCarte(tester)!.courante, 2);
    expect(find.text('En route vers').hitTestable(), findsOneWidget);
    expect(find.text('Lire l’histoire'), findsNothing);
    expect(find.text('Étape 3 sur 3'), findsNothing);

    position.value = const PositionBalade.posee(2);
    await tester.pumpAndSettle();
    expect(find.text('En route vers'), findsNothing);
    expect(find.text('Étape 3 sur 3').hitTestable(), findsOneWidget);
    expect(find.text('Lire l’histoire').hitTestable(), findsOneWidget);

    // En arrière : la même chose.
    tester.widget<FondCarte>(find.byType(FondCarte)).onEtape!(0);
    await tester.pumpAndSettle();
    expect(find.text('En route vers').hitTestable(), findsOneWidget);
  });

  testWidgets('la pastille d’époque ouvre le slider ; le retour Android rend '
      'le panneau', (tester) async {
    await ouvrirApp(tester, db);
    await demarrer(tester);
    await toucher(tester, find.byType(PastilleEpoque));
    expect(find.byType(SliderEpoques), findsOneWidget);
    expect(find.text('Lire l’histoire'), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(SliderEpoques), findsNothing);
    expect(find.text('Lire l’histoire').hitTestable(), findsOneWidget);
  });

  testWidgets('le récit d’une étape s’ouvre sur sa goutte numérotée et mène à '
      'la suite', (tester) async {
    await ouvrirApp(tester, db, reel: true, texte: 0.5);
    await demarrer(tester, titre: _reel);
    await toucher(tester, find.text('Lire l’histoire'));

    expect(
      find.bySemanticsLabel('Carte du lieu : La place des Terreaux'),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(LieuEnOuverture),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
    expect(find.text('La suite'), findsOneWidget);
    expect(find.text('Le palais de la Bourse'), findsOneWidget);
  });

  testWidgets('arrêter demande confirmation, puis rend la carte', (
    tester,
  ) async {
    await ouvrirApp(tester, db);
    await demarrer(tester);
    await tester.tap(poignee);
    await tester.pumpAndSettle();
    await toucher(tester, find.text('Arrêter la balade'));
    await toucher(tester, find.text('Annuler'));
    expect(surCarte(tester), isNotNull);

    await toucher(tester, find.text('Arrêter la balade'));
    await toucher(tester, find.text('Arrêter'));
    expect(surCarte(tester), isNull);
    expect(find.byType(SliderEpoques), findsOneWidget);
    expect(find.textContaining('Étape'), findsNothing);
  });

  testWidgets('ailleurs, la barre ramène à la carte ; la fiche propose '
      '« Reprendre »', (tester) async {
    await ouvrirApp(tester, db);
    await demarrer(tester);
    await toucher(tester, find.text('Profil'));
    await toucher(tester, find.text('Étape 1 sur 3').hitTestable());
    expect(onglet(tester), 0);

    await toucher(tester, find.text('Parcours'));
    await toucher(tester, find.text('Reprendre'));
    expect(onglet(tester), 0);
    expect(find.text('Lire l’histoire').hitTestable(), findsOneWidget);
  });

  testWidgets('l’app rouverte retrouve le parcours sur la carte', (
    tester,
  ) async {
    await ouvrirApp(tester, db);
    await demarrer(tester);
    suivi(tester)
      ..lire('terreaux')
      ..continuer();
    await tester.pumpAndSettle();

    await ouvrirApp(tester, db);
    expect(onglet(tester), 0);
    expect(find.text('Étape 2 sur 3').hitTestable(), findsOneWidget);
    expect(surCarte(tester)!.etapes.first.lue, isTrue);
  });

  testWidgets('petit écran et texte doublé : rien ne déborde, l’action reste '
      'atteignable', (tester) async {
    await ouvrirApp(tester, db, ecran: const Size(320, 640), texte: 2);
    await demarrer(tester);
    expect(tester.takeException(), isNull);
    await toucher(tester, find.text('Lire l’histoire'));
    expect(tester.takeException(), isNull);
  });
}
