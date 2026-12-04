import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:mobile/core/icones/icone.dart';
import 'package:mobile/core/modele_3d/scene_3d.dart';
import 'package:mobile/core/models/failure.dart';
import 'package:mobile/core/router/route_names.dart';
import 'package:mobile/features/pins/data/pins_repository.dart';
import 'package:mobile/features/pins/presentation/pins_ecran.dart';

import '../pins_factices.dart';

/// Monte la fiche au-dessus d'une carte factice, comme dans l'app (pushNamed).
/// Dernière adresse ouverte par la route de la visionneuse.
Uri? _visionneuseOuverte;

Future<GoRouter> _monter(
  WidgetTester tester,
  RepositoryFactice repo, {
  bool lienDirect = false,
}) async {
  _visionneuseOuverte = null;
  final routeur = GoRouter(
    initialLocation: lienDirect ? '/pin/pin-a' : RouteNames.cartePath,
    routes: [
      GoRoute(
        path: RouteNames.cartePath,
        name: RouteNames.carte,
        builder: (_, _) => const Scaffold(body: Text('carte factice')),
      ),
      GoRoute(
        path: RouteNames.pinPath,
        name: RouteNames.pin,
        builder: (_, state) => PinEcran(slug: state.pathParameters['slug']!),
      ),
      GoRoute(
        path: RouteNames.modele3dPath,
        name: RouteNames.modele3d,
        builder: (_, state) {
          _visionneuseOuverte = state.uri;
          return const Scaffold(body: Text('visionneuse factice'));
        },
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        pinsRepositoryProvider.overrideWithValue(repo),
        constructeurScene3dProvider.overrideWithValue(
          (_, _) => const SizedBox.expand(key: Key('scene-factice')),
        ),
      ],
      child: MaterialApp.router(routerConfig: routeur),
    ),
  );
  if (!lienDirect) {
    routeur.pushNamed(RouteNames.pin, pathParameters: {'slug': 'pin-a'});
  }
  await tester.pumpAndSettle();
  return routeur;
}

void main() {
  testWidgets(
    'nominal : titre, catégorie, époque, récit, encart puis sources (R3)',
    (tester) async {
      await _monter(
        tester,
        RepositoryFactice(
          Ok(
            pinFactice(
              postNarratif: const [
                EncartContenu(
                  type: 'le_saviez_vous',
                  texte:
                      'Le saviez-vous. Lyon compte des centaines de traboules.',
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('La Cour des Voraces'), findsOneWidget);
      expect(find.text('Architecture'), findsOneWidget);
      expect(find.text('XIXe siècle'), findsOneWidget);
      expect(find.textContaining('Tu pousses la porte.'), findsOneWidget);
      expect(find.text('Le saviez-vous'), findsOneWidget);
      expect(
        find.text('Lyon compte des centaines de traboules.'),
        findsOneWidget,
      );
      expect(find.text('Sources'), findsOneWidget);
      expect(find.textContaining('Canut — Wikipédia'), findsOneWidget);
      expect(find.textContaining('Wikipédia, CC BY-SA'), findsOneWidget);

      // Un seul défilement, sans onglets (CF6) ; pas d'accès 3D sans modèle (R5).
      expect(find.byType(TabBar), findsNothing);
      expect(find.text('Voir en 3D'), findsNothing);
    },
  );

  testWidgets('sans encart, le récit enchaîne sur les sources (R6 de D2.6)', (
    tester,
  ) async {
    await _monter(tester, RepositoryFactice(Ok(pinFactice())));

    expect(find.text('Le saviez-vous'), findsNothing);
    expect(find.text('Sources'), findsOneWidget);
  });

  testWidgets('erreur : message et « Réessayer » relance la lecture', (
    tester,
  ) async {
    final repo = RepositoryFactice(const Err(InconnueFailure('illisible')));
    await _monter(tester, repo);

    expect(find.text('Erreur de chargement'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);

    repo.resultat = Ok(pinFactice());
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();

    expect(find.text('La Cour des Voraces'), findsOneWidget);
    expect(repo.appels, 2);
  });

  testWidgets('pin retiré : message puis retour à la carte (CF7)', (
    tester,
  ) async {
    await _monter(
      tester,
      RepositoryFactice(const Err(ValidationFailure('introuvable'))),
    );

    expect(
      find.text('Ce pin a été retiré. Retour à la carte.'),
      findsOneWidget,
    );
    expect(find.text('carte factice'), findsOneWidget);
    expect(find.byType(PinEcran), findsNothing);
  });

  testWidgets(
    'lien vers un pin retiré depuis une fiche ouverte : retour à la carte',
    (tester) async {
      final repo = RepositoryFactice(Ok(pinFactice()));
      final routeur = await _monter(tester, repo, lienDirect: true);
      expect(find.text('La Cour des Voraces'), findsOneWidget);

      // Même route, autre slug : l'écran peut être réutilisé (lien web).
      repo.resultat = const Err(ValidationFailure('introuvable'));
      routeur.goNamed(RouteNames.pin, pathParameters: {'slug': 'pin-retire'});
      await tester.pumpAndSettle();

      expect(find.text('carte factice'), findsOneWidget);
      expect(find.byType(PinEcran), findsNothing);
    },
  );

  testWidgets('ouverte depuis la carte, le retour y revient', (tester) async {
    await _monter(tester, RepositoryFactice(Ok(pinFactice())));

    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();

    expect(find.text('carte factice'), findsOneWidget);
  });

  testWidgets('ouverte par un lien direct, la fiche a quand même un retour', (
    tester,
  ) async {
    await _monter(
      tester,
      RepositoryFactice(Ok(pinFactice())),
      lienDirect: true,
    );

    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();

    expect(find.text('carte factice'), findsOneWidget);
  });

  testWidgets('la pastille de catégorie porte son icône', (tester) async {
    await _monter(tester, RepositoryFactice(Ok(pinFactice())));

    final icones = tester.widgetList<IconeApp>(find.byType(IconeApp));
    expect(icones.map((i) => i.icone), contains(Icone.catArchitecture));
  });

  group('vignette 3D (CAP-D8.1, DEC-117)', () {
    // Un écran de téléphone : le carré prend la largeur de la fiche.
    void enTelephone(WidgetTester tester) {
      tester.view
        ..physicalSize = const Size(1170, 2532)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
    }

    const fontaine = Modele3dContenu(
      slug: 'fontaine-des-jacobins',
      titre: 'La fontaine des Jacobins',
      chemin: 'assets/modeles/fontaine.glb',
      sources: ['sketchfab'],
      attribution: 'HoangHiepVu, CC BY 4.0',
      lienSource: 'https://sketchfab.com/modele',
    );

    testWidgets('le modèle tourne dans un carré, crédit en légende', (
      tester,
    ) async {
      enTelephone(tester);
      await _monter(
        tester,
        RepositoryFactice(Ok(pinFactice(modele3d: fontaine))),
      );

      final vignette = find.byKey(const Key('vignette-3d'));
      expect(vignette, findsOneWidget);
      final taille = tester.getSize(vignette);
      expect(taille.width, taille.height);
      expect(
        find.descendant(
          of: vignette,
          matching: find.byKey(const Key('scene-factice')),
        ),
        findsOneWidget,
      );
      final scene = tester.widget<Scene3d>(find.byType(Scene3d));
      expect(scene.manipulable, isFalse);
      expect(find.text('HoangHiepVu, CC BY 4.0'), findsOneWidget);
      // Plus de bouton Material « Voir en 3D » : le bouton d'agrandissement.
      expect(find.byType(OutlinedButton), findsNothing);
      expect(find.byTooltip('Voir en 3D'), findsOneWidget);
    });

    testWidgets('le bouton en bas à droite ouvre la visionneuse', (
      tester,
    ) async {
      enTelephone(tester);
      await _monter(
        tester,
        RepositoryFactice(Ok(pinFactice(modele3d: fontaine))),
      );

      final vignette = tester.getRect(find.byKey(const Key('vignette-3d')));
      final bouton = tester.getCenter(find.byTooltip('Voir en 3D'));
      expect(bouton.dx, greaterThan(vignette.center.dx));
      expect(bouton.dy, greaterThan(vignette.center.dy));

      await tester.ensureVisible(find.byTooltip('Voir en 3D'));
      await tester.tap(find.byTooltip('Voir en 3D'));
      await tester.pumpAndSettle();

      expect(find.text('visionneuse factice'), findsOneWidget);
      expect(_visionneuseOuverte?.pathSegments.last, 'fontaine-des-jacobins');
      expect(
        _visionneuseOuverte?.queryParameters['chemin'],
        'assets/modeles/fontaine.glb',
      );
      expect(
        _visionneuseOuverte?.queryParameters['source'],
        'https://sketchfab.com/modele',
      );
    });

    testWidgets('toucher la vignette ouvre aussi la visionneuse', (
      tester,
    ) async {
      enTelephone(tester);
      await _monter(
        tester,
        RepositoryFactice(Ok(pinFactice(modele3d: fontaine))),
      );

      await tester.ensureVisible(find.byKey(const Key('vignette-3d')));
      await tester.tap(find.byKey(const Key('vignette-3d')));
      await tester.pumpAndSettle();

      expect(find.text('visionneuse factice'), findsOneWidget);
    });
  });
}
