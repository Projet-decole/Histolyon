import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
Future<GoRouter> _monter(
  WidgetTester tester,
  RepositoryFactice repo, {
  bool lienDirect = false,
}) async {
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
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        pinsRepositoryProvider.overrideWithValue(repo),
        constructeurScene3dProvider.overrideWithValue(
          (_, _) => const _SceneFactice(),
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

  testWidgets('une catégorie longue en très grand texte passe à la ligne, '
      'sans déborder', (tester) async {
    // La vraie police : celle des tests est bien plus large.
    await (FontLoader(
      'Inter',
    )..addFont(rootBundle.load('assets/fonts/Inter-Variable.ttf'))).load();
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _monter(
      tester,
      RepositoryFactice(
        Ok(pinFactice(categorie: 'Patrimoine vivant et traditions')),
      ),
    );
    expect(find.text('Patrimoine vivant et traditions'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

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

    Future<void> monterFontaine(WidgetTester tester) async {
      enTelephone(tester);
      _creationsScene = 0;
      await _monter(
        tester,
        RepositoryFactice(Ok(pinFactice(modele3d: fontaine))),
      );
      await tester.ensureVisible(find.byKey(const Key('vignette-3d')));
      await tester.pumpAndSettle();
    }

    Future<void> agrandir(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Voir en 3D'));
      await tester.pumpAndSettle();
    }

    testWidgets('le modèle est dans un carré, crédit en légende', (
      tester,
    ) async {
      await monterFontaine(tester);

      final vignette = find.byKey(const Key('vignette-3d'));
      final taille = tester.getSize(vignette);
      expect(taille.width, taille.height);
      expect(
        find.descendant(of: vignette, matching: find.byType(_SceneFactice)),
        findsOneWidget,
      );
      expect(find.text('HoangHiepVu, CC BY 4.0'), findsOneWidget);
      expect(find.byType(OutlinedButton), findsNothing);
      // Bouton d'agrandissement en bas à droite du carré.
      final rect = tester.getRect(vignette);
      final bouton = tester.getCenter(find.byTooltip('Voir en 3D'));
      expect(bouton.dx, greaterThan(rect.center.dx));
      expect(bouton.dy, greaterThan(rect.center.dy));
    });

    testWidgets('dans le carré, un glissé horizontal fait tourner le modèle', (
      tester,
    ) async {
      await monterFontaine(tester);
      final scene = tester.widget<Scene3d>(find.byType(Scene3d));

      await tester.drag(
        find.byKey(const Key('vignette-3d')),
        const Offset(-120, 0),
      );
      await tester.pumpAndSettle();

      expect(scene.controle.rotation, isNot(0));
    });

    testWidgets('dans le carré, un glissé vertical fait défiler la fiche', (
      tester,
    ) async {
      await monterFontaine(tester);
      final avant = tester.getTopLeft(find.byKey(const Key('vignette-3d')));
      final scene = tester.widget<Scene3d>(find.byType(Scene3d));

      await tester.drag(
        find.byKey(const Key('vignette-3d')),
        const Offset(0, 150),
      );
      await tester.pumpAndSettle();

      // La fiche est tout en bas : elle remonte vers le récit.
      expect(
        tester.getTopLeft(find.byKey(const Key('vignette-3d'))).dy,
        greaterThan(avant.dy),
      );
      expect(scene.controle.rotation, 0);
    });

    testWidgets('agrandi, le même modèle remplit l’écran, sans être rechargé', (
      tester,
    ) async {
      await monterFontaine(tester);
      expect(_creationsScene, 1);

      await agrandir(tester);

      expect(find.byType(_SceneFactice), findsOneWidget);
      expect(
        tester.getRect(find.byType(_SceneFactice)),
        Offset.zero & tester.view.physicalSize / 3,
      );
      expect(_creationsScene, 1);
      // Titre, crédit et source restent accessibles (CAP-D8.2 R3).
      expect(
        find.descendant(
          of: find.byKey(const Key('plein-ecran-3d')),
          matching: find.text('La fontaine des Jacobins'),
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp('Sources de la reconstitution')),
        findsOneWidget,
      );
    });

    testWidgets('fermé, le modèle revient dans le carré, toujours le même', (
      tester,
    ) async {
      await monterFontaine(tester);
      await agrandir(tester);

      await tester.tap(find.byTooltip('Fermer la vue 3D'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('plein-ecran-3d')), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const Key('vignette-3d')),
          matching: find.byType(_SceneFactice),
        ),
        findsOneWidget,
      );
      expect(_creationsScene, 1);
    });

    testWidgets('le retour du système ferme la vue 3D, pas la fiche', (
      tester,
    ) async {
      await monterFontaine(tester);
      await agrandir(tester);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('plein-ecran-3d')), findsNothing);
      expect(find.byKey(const Key('vignette-3d')), findsOneWidget);
    });
  });

  group('récit qui s’écrit (DEC-121)', () {
    const fleche = 'Afficher tout le récit';

    /// Ouvre la fiche sans attendre la fin de l'écriture.
    Future<void> ouvrir(WidgetTester tester, {bool reduit = false}) async {
      final routeur = GoRouter(
        initialLocation: '/pin/pin-a',
        routes: [
          GoRoute(
            path: RouteNames.pinPath,
            name: RouteNames.pin,
            builder: (_, state) =>
                PinEcran(slug: state.pathParameters['slug']!),
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            pinsRepositoryProvider.overrideWithValue(
              RepositoryFactice(
                Ok(
                  pinFactice(
                    postNarratif: const [
                      EncartContenu(
                        type: 'le_saviez_vous',
                        texte: 'Lyon compte des centaines de traboules.',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          child: MediaQuery(
            data: MediaQueryData(disableAnimations: reduit),
            child: MaterialApp.router(routerConfig: routeur),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
    }

    double opaciteEncarts(WidgetTester tester) => tester
        .widget<AnimatedOpacity>(
          find.ancestor(
            of: find.text('Sources'),
            matching: find.byType(AnimatedOpacity),
          ),
        )
        .opacity;

    testWidgets('pendant l’écriture, une flèche discrète est en bas', (
      tester,
    ) async {
      await ouvrir(tester);

      final bouton = find.byTooltip(fleche);
      expect(bouton.hitTestable(), findsOneWidget);
      final ecran = tester.view.physicalSize / tester.view.devicePixelRatio;
      final centre = tester.getCenter(bouton);
      expect(centre.dx, closeTo(ecran.width / 2, 1));
      expect(centre.dy, greaterThan(ecran.height * 0.8));
      expect(opaciteEncarts(tester), 0);
      await tester.pumpAndSettle();
    });

    testWidgets('la flèche affiche tout le récit, puis s’efface', (
      tester,
    ) async {
      await ouvrir(tester);

      await tester.tap(find.byTooltip(fleche));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(opaciteEncarts(tester), 1);
      await tester.pumpAndSettle();
      expect(find.byTooltip(fleche).hitTestable(), findsNothing);
    });

    testWidgets('faire défiler la fiche affiche tout le récit', (tester) async {
      await ouvrir(tester);

      await tester.drag(find.byType(ListView), const Offset(0, -100));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(opaciteEncarts(tester), 1);
      await tester.pumpAndSettle();
    });

    testWidgets('en mouvement réduit, pas de flèche', (tester) async {
      await ouvrir(tester, reduit: true);
      await tester.pumpAndSettle();

      expect(find.byTooltip(fleche), findsNothing);
    });
  });
}

/// Nombre de moteurs 3D factices créés : un seul tant que le modèle n'est
/// pas rechargé.
int _creationsScene = 0;

class _SceneFactice extends StatefulWidget {
  const _SceneFactice();

  @override
  State<_SceneFactice> createState() => _SceneFacticeState();
}

class _SceneFacticeState extends State<_SceneFactice> {
  @override
  void initState() {
    super.initState();
    _creationsScene++;
  }

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}
