import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/modele_3d/scene_3d.dart';
import 'package:mobile/core/navigation/bouton_retour.dart';
import 'package:mobile/features/immersion/presentation/immersion_ecran.dart';
import 'package:mobile/features/immersion/presentation/immersion_viewer.dart';

const _consigne = 'Glissez pour tourner, pincez pour approcher';
const _chargement = 'Chargement de la reconstitution…';

/// Moteur 3D factice : une boîte, qui se dit chargée si [charge] est vrai.
ConstructeurScene3d _moteurFactice({bool charge = false}) => (context, scene) {
  if (charge) {
    WidgetsBinding.instance.addPostFrameCallback((_) => scene.onCharge?.call());
  }
  return const SizedBox.expand(key: Key('moteur-3d'));
};

Future<void> _monter(
  WidgetTester tester,
  Widget ecran, {
  bool charge = false,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        constructeurScene3dProvider.overrideWithValue(
          _moteurFactice(charge: charge),
        ),
      ],
      child: MaterialApp(home: ecran),
    ),
  );
  await tester.pump();
}

double _opacite(WidgetTester tester, String texte) => tester
    .widget<AnimatedOpacity>(
      find
          .ancestor(
            of: find.text(texte),
            matching: find.byType(AnimatedOpacity),
          )
          .first,
    )
    .opacity;

void main() {
  testWidgets(
    'affiche le modèle GLB configuré, son titre et son crédit discret',
    (tester) async {
      await _monter(
        tester,
        const Modele3dEcran(
          slug: 'fontaine-bartholdi',
          modelUrl: 'http://127.0.0.1:8766/place_des_terreaux_-_lyon.glb',
          sourceUrl: 'https://sketchfab.com/3d-models/place-des-terreaux-lyon-ebfc82e2176e48f2b3ec339922ee4c5a',
          titre: 'Place des Terreaux, Lyon',
          attribution: 'JeromeD · CC BY 4.0',
        ),
      );

      final viewer = tester.widget<ImmersionViewer>(
        find.byType(ImmersionViewer),
      );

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
      expect(
        find.textContaining('JeromeD · CC BY 4.0', findRichText: true),
        findsOneWidget,
      );
      expect(find.byKey(const Key('moteur-3d')), findsOneWidget);
      // Le crédit est la ligne qui ouvre les sources (DEC-117), sans bouton.
      expect(find.text('Voir la source et la licence'), findsNothing);
      expect(
        find.bySemanticsLabel(RegExp('Sources de la reconstitution')),
        findsOneWidget,
      );
    },
  );

  testWidgets('le retour est la pastille de l’app, pas la flèche Material', (
    tester,
  ) async {
    await _monter(
      tester,
      const Modele3dEcran(slug: 'x', modelUrl: 'assets/modeles/x.glb'),
    );

    expect(find.byIcon(Icons.arrow_back), findsNothing);
    expect(
      find.descendant(
        of: find.byTooltip('Retour au pin'),
        matching: find.byType(PastilleIcone),
      ),
      findsOneWidget,
    );
  });

  testWidgets('chargement discret, effacé une fois le modèle chargé', (
    tester,
  ) async {
    await _monter(
      tester,
      const Modele3dEcran(slug: 'x', modelUrl: 'assets/modeles/x.glb'),
    );
    expect(find.text(_chargement), findsOneWidget);

    await _monter(
      tester,
      const Modele3dEcran(slug: 'y', modelUrl: 'assets/modeles/y.glb'),
      charge: true,
    );
    await tester.pumpAndSettle();
    expect(find.text(_chargement), findsNothing);
  });

  testWidgets('la consigne de geste s’efface d’elle-même', (tester) async {
    await _monter(
      tester,
      const Modele3dEcran(slug: 'x', modelUrl: 'assets/modeles/x.glb'),
      charge: true,
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(_opacite(tester, _consigne), 1);

    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(_opacite(tester, _consigne), 0);
  });

  testWidgets('la consigne s’efface au premier toucher', (tester) async {
    await _monter(
      tester,
      const Modele3dEcran(slug: 'x', modelUrl: 'assets/modeles/x.glb'),
      charge: true,
    );
    await tester.pump(const Duration(milliseconds: 500));

    await tester.tap(find.byKey(const Key('moteur-3d')), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(_opacite(tester, _consigne), 0);
  });

  testWidgets('ouvre tout GLB valide sans imposer de métadonnées', (
    tester,
  ) async {
    await _monter(
      tester,
      const Modele3dEcran(
        slug: 'monument-test',
        modelUrl: 'https://example.com/monument.glb',
      ),
    );

    final viewer = tester.widget<ImmersionViewer>(find.byType(ImmersionViewer));

    expect(viewer.modelRef, Uri.https('example.com', '/monument.glb'));
    expect(viewer.titre, 'Monument Test');
    expect(viewer.attribution, isNull);
    expect(viewer.sourceRef, isNull);
    expect(viewer.scale, isNull);
    expect(
      find.bySemanticsLabel(RegExp('Sources de la reconstitution')),
      findsNothing,
    );
  });

  testWidgets('ouvre un modèle embarqué dans les assets de l’app', (
    tester,
  ) async {
    await _monter(
      tester,
      const Modele3dEcran(
        slug: 'fontaine-bartholdi',
        modelUrl: 'assets/modeles/fontaine-bartholdi.glb',
      ),
    );

    final viewer = tester.widget<ImmersionViewer>(find.byType(ImmersionViewer));

    expect(viewer.modelRef, Uri.parse('assets/modeles/fontaine-bartholdi.glb'));
    expect(find.byKey(const Key('moteur-3d')), findsOneWidget);
  });

  testWidgets('un modèle inconnu affiche l’état indisponible', (tester) async {
    await _monter(tester, const Modele3dEcran(slug: 'inconnu'));

    expect(find.text('Le modèle 3D est indisponible.'), findsOneWidget);
    expect(find.byType(ImmersionViewer), findsNothing);
  });

  testWidgets('refuse un chemin local hors des assets', (tester) async {
    await _monter(
      tester,
      const Modele3dEcran(slug: 'x', modelUrl: '/tmp/fontaine.glb'),
    );

    expect(find.text('Le modèle 3D est indisponible.'), findsOneWidget);
    expect(find.byType(ImmersionViewer), findsNothing);
  });

  testWidgets('refuse un modèle HTTP hors de la machine locale', (
    tester,
  ) async {
    await _monter(
      tester,
      const Modele3dEcran(
        slug: 'fontaine-bartholdi',
        modelUrl: 'http://example.com/fontaine.glb',
        sourceUrl: 'https://sketchfab.com/3d-models/place-des-terreaux-lyon-ebfc82e2176e48f2b3ec339922ee4c5a',
      ),
    );

    expect(find.text('Le modèle 3D est indisponible.'), findsOneWidget);
    expect(find.byType(ImmersionViewer), findsNothing);
  });
}
