import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:mobile/core/icones/icone.dart';
import 'package:mobile/core/router/route_names.dart';
import 'package:mobile/features/carte/domain/pins_visibles.dart';
import 'package:mobile/features/carte/presentation/goutte_pin.dart';
import 'package:mobile/features/carte/presentation/pastille_pin.dart';

const _pin = PinCarte(
  slug: 'cour-des-voraces',
  titre: 'La Cour des Voraces',
  categorie: 'Architecture',
  categorieSlug: 'architecture',
  epoques: ['xixe_siecle'],
  lat: 45.7706,
  lon: 4.8298,
);

Future<List<String>> _monter(
  WidgetTester tester, {
  bool selectionne = false,
}) async {
  final ouverts = <String>[];
  final routeur = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(
          body: Center(child: PastillePin(pin: _pin)),
        ),
      ),
      GoRoute(
        path: RouteNames.pinPath,
        name: RouteNames.pin,
        builder: (_, etat) {
          ouverts.add(etat.pathParameters['slug']!);
          return const Text('fiche');
        },
      ),
    ],
  );
  await tester.pumpWidget(MaterialApp.router(routerConfig: routeur));
  return ouverts;
}

void main() {
  testWidgets('CF7 : le nom accessible dit la catégorie et le lieu', (
    tester,
  ) async {
    await _monter(tester);

    expect(
      find.bySemanticsLabel('Architecture, La Cour des Voraces'),
      findsOneWidget,
    );
  });

  testWidgets('CF1 : la goutte porte la couleur éditoriale (R4)', (
    tester,
  ) async {
    await _monter(tester);

    final goutte = tester.widget<GouttePin>(find.byType(GouttePin));
    expect(goutte.couleur, TOK_COLOR_PIN_EDITORIAL);
  });

  testWidgets("CF1 : la goutte porte l'icône de sa catégorie (R3)", (
    tester,
  ) async {
    await _monter(tester);

    final icone = tester.widget<IconeApp>(find.byType(IconeApp));
    expect(icone.icone, Icone.catArchitecture);
    expect(icone.taille, TailleIcone.xs);
  });

  testWidgets('toucher le pin ouvre sa fiche', (tester) async {
    final ouverts = await _monter(tester);

    await tester.tap(find.byType(PastillePin));
    await tester.pumpAndSettle();

    expect(ouverts, ['cour-des-voraces']);
    expect(find.text('fiche'), findsOneWidget);
  });

  testWidgets('la zone de toucher fait au moins 48 points', (tester) async {
    await _monter(tester);

    final taille = tester.getSize(find.byType(PastillePin));
    expect(taille.width, greaterThanOrEqualTo(48));
    expect(taille.height, greaterThanOrEqualTo(48));
  });

  testWidgets('le pin apparaît en douceur, puis à sa taille', (tester) async {
    await _monter(tester);

    double echelle() => tester
        .widget<Transform>(
          find
              .descendant(
                of: find.byType(PastillePin),
                matching: find.byType(Transform),
              )
              .first,
        )
        .transform
        .getMaxScaleOnAxis();
    expect(echelle(), lessThan(1));
    await tester.pumpAndSettle();
    expect(echelle(), closeTo(1, 1e-6));
  });

  testWidgets("sélectionné, le pin grandit sur sa pointe", (tester) async {
    await _monter(tester, selectionne: true);
    await tester.pumpAndSettle();

    final echelle = tester.widget<AnimatedScale>(find.byType(AnimatedScale));
    expect(echelle.scale, greaterThan(1));
    expect(echelle.alignment, Alignment.bottomCenter);
  });

  testWidgets("appuyé, le pin s'enfonce", (tester) async {
    await _monter(tester);
    await tester.pumpAndSettle();

    final geste = await tester.startGesture(
      tester.getCenter(find.byType(PastillePin)),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
      lessThan(1),
    );
    await geste.cancel();
  });
}
