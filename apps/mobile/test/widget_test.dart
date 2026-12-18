// Test de composition root : l'app démarre sur la coquille à trois onglets.
// N'appelle pas `demarrer()` (Supabase.initialize nécessite un réseau/env
// réels) : on pompe directement HistoLyonApp sous son propre ProviderScope,
// comme le ferait bootstrap.dart après l'initialisation.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:mobile/app/bootstrap.dart';
import 'package:mobile/core/router/route_names.dart';
import 'package:mobile/features/parcours/presentation/parcours_ecran.dart';

void main() {
  testWidgets("l'app démarre sur la Carte avec trois onglets", (tester) async {
    await tester.pumpWidget(const ProviderScope(child: HistoLyonApp()));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(3));
    // Écran Carte (#98) : la carte et son attribution, plus le texte provisoire.
    expect(find.text('Carte — à venir'), findsNothing);
    expect(
      find.text('© OpenStreetMap contributors · Protomaps'),
      findsOneWidget,
    );
  });

  testWidgets("toucher l'onglet Parcours affiche la surface Parcours", (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: HistoLyonApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Parcours'));
    await tester.pumpAndSettle();

    // Sans Supabase configuré (cas de ce test, comme du MVP sur contenu
    // embarqué), le catalogue affiche son message d'erreur sans planter.
    expect(find.byType(ParcoursEcran), findsOneWidget);
    expect(find.textContaining('n’a pas pu être chargé'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // Écrans plein écran : ouverts par pushNamed pour garder les onglets
  // dessous (bouton retour, geste retour Android).
  testWidgets(
    'la route nommée pin ouvre la fiche au-dessus des onglets, puis retour',
    (tester) async {
      await tester.pumpWidget(const ProviderScope(child: HistoLyonApp()));
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(NavigationBar));
      GoRouter.of(
        context,
      ).pushNamed(RouteNames.pin, pathParameters: {'slug': 'cour-des-voraces'});
      await tester.pumpAndSettle();

      expect(find.text('La Cour des Voraces'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      await tester.tap(find.byTooltip('Retour'));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsOneWidget);
    },
  );

  testWidgets(
    'la route nommée modele3d ouvre la vue 3D au-dessus des onglets',
    (tester) async {
      await tester.pumpWidget(const ProviderScope(child: HistoLyonApp()));
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(NavigationBar));
      GoRouter.of(
        context,
      ).pushNamed(RouteNames.modele3d, pathParameters: {'slug': 'basilique'});
      await tester.pumpAndSettle();

      expect(find.text('Le modèle 3D est indisponible.'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    },
  );
}
