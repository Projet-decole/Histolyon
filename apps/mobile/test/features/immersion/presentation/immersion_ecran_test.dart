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
          viewerBuilder: (context, modelRef) =>
              const SizedBox(key: Key('moteur-3d')),
        ),
      ),
    );

    final viewer = tester.widget<ImmersionViewer>(find.byType(ImmersionViewer));

    expect(
      viewer.modelRef,
      Uri.https(
        'sketchfab.com',
        '/models/5523be2e355441679b8fad667176c97b/embed',
      ),
    );
    expect(find.byKey(const Key('moteur-3d')), findsOneWidget);
  });

  testWidgets('un modèle inconnu affiche l’état indisponible', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Modele3dEcran(slug: 'inconnu')),
    );

    expect(find.text('Ce modèle 3D est indisponible.'), findsOneWidget);
    expect(find.byType(ImmersionViewer), findsNothing);
  });
}
