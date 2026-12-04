import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/features/immersion/presentation/immersion_ecran.dart';
import 'package:mobile/features/immersion/presentation/immersion_viewer.dart';

void main() {
  testWidgets('affiche le modèle GLB configuré et sa licence', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Modele3dEcran(
          slug: 'fontaine-bartholdi',
          modelUrl: 'http://127.0.0.1:8766/place_des_terreaux_-_lyon.glb',
          sourceUrl: 'https://sketchfab.com/3d-models/place-des-terreaux-lyon-ebfc82e2176e48f2b3ec339922ee4c5a',
          titre: 'Place des Terreaux, Lyon',
          attribution: 'JeromeD · CC BY 4.0',
          viewerBuilder: (context, modelRef) =>
              const SizedBox(key: Key('moteur-3d')),
        ),
      ),
    );

    final viewer = tester.widget<ImmersionViewer>(find.byType(ImmersionViewer));

    expect(
      viewer.modelRef,
      Uri.parse('http://127.0.0.1:8766/place_des_terreaux_-_lyon.glb'),
    );
    expect(
      viewer.sourceRef,
      Uri.https(
        'sketchfab.com',
        '/3d-models/place-des-terreaux-lyon-ebfc82e2176e48f2b3ec339922ee4c5a',
      ),
    );
    expect(find.text('Place des Terreaux, Lyon'), findsOneWidget);
    expect(find.text('JeromeD · CC BY 4.0'), findsOneWidget);
    expect(find.text('Voir la source et la licence'), findsOneWidget);
    expect(find.byKey(const Key('moteur-3d')), findsOneWidget);
  });

  testWidgets('un modèle inconnu affiche l’état indisponible', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Modele3dEcran(slug: 'inconnu')),
    );

    expect(find.text('Le modèle 3D est indisponible.'), findsOneWidget);
    expect(find.byType(ImmersionViewer), findsNothing);
  });

  testWidgets('ouvre tout GLB valide sans imposer de métadonnées', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Modele3dEcran(
          slug: 'monument-test',
          modelUrl: 'https://example.com/monument.glb',
          viewerBuilder: (context, modelRef) =>
              const SizedBox(key: Key('moteur-3d')),
        ),
      ),
    );

    final viewer = tester.widget<ImmersionViewer>(find.byType(ImmersionViewer));

    expect(viewer.modelRef, Uri.https('example.com', '/monument.glb'));
    expect(viewer.titre, 'Monument Test');
    expect(viewer.attribution, isNull);
    expect(viewer.sourceRef, isNull);
    expect(viewer.scale, isNull);
    expect(find.text('Voir la source et la licence'), findsNothing);
    expect(
      find.text('Glisser : tourner · 2 doigts : déplacer / zoomer'),
      findsOneWidget,
    );
  });

  testWidgets('ouvre un modèle embarqué dans les assets de l’app', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Modele3dEcran(
          slug: 'fontaine-bartholdi',
          modelUrl: 'assets/modeles/fontaine-bartholdi.glb',
          viewerBuilder: (context, modelRef) =>
              const SizedBox(key: Key('moteur-3d')),
        ),
      ),
    );

    final viewer = tester.widget<ImmersionViewer>(find.byType(ImmersionViewer));

    expect(viewer.modelRef, Uri.parse('assets/modeles/fontaine-bartholdi.glb'));
    expect(find.byKey(const Key('moteur-3d')), findsOneWidget);
  });

  testWidgets('refuse un chemin local hors des assets', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Modele3dEcran(slug: 'x', modelUrl: '/tmp/fontaine.glb'),
      ),
    );

    expect(find.text('Le modèle 3D est indisponible.'), findsOneWidget);
    expect(find.byType(ImmersionViewer), findsNothing);
  });

  testWidgets('refuse un modèle HTTP hors de la machine locale', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Modele3dEcran(
          slug: 'fontaine-bartholdi',
          modelUrl: 'http://example.com/fontaine.glb',
          sourceUrl: 'https://sketchfab.com/3d-models/place-des-terreaux-lyon-ebfc82e2176e48f2b3ec339922ee4c5a',
        ),
      ),
    );

    expect(find.text('Le modèle 3D est indisponible.'), findsOneWidget);
    expect(find.byType(ImmersionViewer), findsNothing);
  });
}
