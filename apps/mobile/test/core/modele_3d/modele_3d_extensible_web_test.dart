import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

import 'package:mobile/core/modele_3d/modele_3d_extensible.dart';
import 'package:mobile/core/modele_3d/scene_3d.dart';
import 'package:mobile/features/immersion/presentation/immersion_viewer.dart';

const _chargement = 'Chargement de la reconstitution…';

/// Moteur factice qui se dit chargé dès qu'il est monté, comme la
/// visionneuse quand son événement `load` arrive.
ConstructeurScene3d _moteur() => (context, scene) {
  WidgetsBinding.instance.addPostFrameCallback((_) => scene.onCharge?.call());
  return const SizedBox.expand(key: Key('moteur-3d'));
};

Future<void> _monter(WidgetTester tester, Widget enfant) async {
  tester.view.physicalSize = const Size(1290, 2796);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [constructeurScene3dProvider.overrideWithValue(_moteur())],
      child: MaterialApp(home: Scaffold(body: enfant)),
    ),
  );
  await tester.pumpAndSettle();
}

final _vignette = Modele3dExtensible(
  modele: Uri.parse('assets/modeles/fontaine-jacobins-2k.glb'),
  titre: 'La fontaine des Jacobins',
  web: true,
);

// Sur le web, la visionneuse est un élément HTML sous le canevas Flutter :
// sans intercepteur, elle prend les clics des boutons posés sur elle (#229).
void main() {
  testWidgets('sur le web, le carré arrête les gestes de la visionneuse', (
    tester,
  ) async {
    await _monter(tester, SingleChildScrollView(child: _vignette));

    expect(
      find.ancestor(
        of: find.byTooltip('Voir en 3D'),
        matching: find.byType(PointerInterceptor),
      ),
      findsOneWidget,
    );
  });

  testWidgets('sur le web, la vignette chargée efface son étiquette', (
    tester,
  ) async {
    await _monter(tester, SingleChildScrollView(child: _vignette));

    expect(find.text(_chargement), findsNothing);
  });

  testWidgets('sur le web, « Fermer » du plein écran reste touchable', (
    tester,
  ) async {
    await _monter(tester, SingleChildScrollView(child: _vignette));
    await tester.tap(find.byTooltip('Voir en 3D'));
    await tester.pumpAndSettle();

    expect(
      find.ancestor(
        of: find.byTooltip('Fermer la vue 3D'),
        matching: find.byType(PointerInterceptor),
      ),
      findsOneWidget,
    );
  });

  testWidgets('sur le web, le retour de la visionneuse reste touchable', (
    tester,
  ) async {
    await _monter(
      tester,
      ImmersionViewer(
        modelRef: Uri.parse('assets/modeles/fontaine-jacobins-2k.glb'),
        titre: 'La fontaine des Jacobins',
        onBack: () {},
        web: true,
      ),
    );

    expect(
      find.ancestor(
        of: find.byTooltip('Retour au pin'),
        matching: find.byType(PointerInterceptor),
      ),
      findsOneWidget,
    );
  });

  testWidgets('sur Android, aucun intercepteur', (tester) async {
    await _monter(
      tester,
      SingleChildScrollView(
        child: Modele3dExtensible(
          modele: Uri.parse('assets/modeles/fontaine-jacobins-2k.glb'),
          titre: 'La fontaine des Jacobins',
          web: false,
        ),
      ),
    );

    expect(find.byType(PointerInterceptor), findsNothing);
  });
}
