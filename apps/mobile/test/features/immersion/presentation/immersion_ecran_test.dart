import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/features/immersion/presentation/immersion_ecran.dart';
import 'package:mobile/features/immersion/presentation/immersion_viewer.dart';

void main() {
  testWidgets('ouvre le modèle Sketchfab dans la visionneuse', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Modele3dEcran(
          slug: 'fontaine-bartholdi',
          modelUrl: 'http://127.0.0.1:8766/place_des_terreaux_-_lyon.glb',
          sourceUrl: 'https://sketchfab.com/3d-models/fontaine-bartholdi-place-des-terreaux-lyon-5523be2e355441679b8fad667176c97b',
          viewerBuilder: (context, modelRef) =>
              const SizedBox(key: Key('moteur-3d')),
        ),
      ),
    );

    final viewer = tester.widget<ImmersionViewer>(find.byType(ImmersionViewer));

    expect(
      viewer.modelRef,
      Uri.https(
        '127.0.0.1:8766',
        '/place_des_terreaux_-_lyon.glb',
      ),
    );
    expect(
      viewer.sourceRef,
      Uri.https(
        'sketchfab.com',
        '/3d-models/fontaine-bartholdi-place-des-terreaux-lyon-5523be2e355441679b8fad667176c97b',
      ),
    );
    expect(
      find.text('Fontaine Bartholdi, Place des Terreaux, Lyon'),
      findsOneWidget,
    );
    expect(find.text('Modèle par 3Di · Sketchfab'), findsOneWidget);
    expect(find.text('Voir la source sur Sketchfab'), findsOneWidget);
    expect(find.byKey(const Key('moteur-3d')), findsOneWidget);
  });

  testWidgets('un modèle inconnu affiche l’état indisponible', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Modele3dEcran(slug: 'inconnu')),
    );

    expect(find.text('Ce modèle 3D est indisponible.'), findsOneWidget);
    expect(find.byType(ImmersionViewer), findsNothing);
  });

  testWidgets('refuse un modèle HTTP hors de la machine locale', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Modele3dEcran(
          slug: 'fontaine-bartholdi',
          modelUrl: 'http://example.com/fontaine.glb',
          sourceUrl:
              'https://sketchfab.com/3d-models/fontaine-bartholdi-place-des-terreaux-lyon-5523be2e355441679b8fad667176c97b',
        ),
      ),
    );

    expect(find.text('Ce modèle 3D est indisponible.'), findsOneWidget);
    expect(find.byType(ImmersionViewer), findsNothing);
  });
}
