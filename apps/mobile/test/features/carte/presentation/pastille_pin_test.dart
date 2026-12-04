import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:mobile/core/router/route_names.dart';
import 'package:mobile/features/carte/domain/pins_visibles.dart';
import 'package:mobile/features/carte/presentation/pastille_pin.dart';

const _pin = PinCarte(
  slug: 'cour-des-voraces',
  titre: 'La Cour des Voraces',
  categorie: 'Architecture',
  epoques: ['xixe_siecle'],
  lat: 45.7706,
  lon: 4.8298,
);

Future<List<String>> _monter(WidgetTester tester) async {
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

  testWidgets('CF1 : la pastille porte la couleur éditoriale (R4)', (
    tester,
  ) async {
    await _monter(tester);

    final decor = tester
        .widgetList<DecoratedBox>(
          find.descendant(
            of: find.byType(PastillePin),
            matching: find.byType(DecoratedBox),
          ),
        )
        .map((d) => d.decoration)
        .whereType<BoxDecoration>();
    expect(decor.map((d) => d.color), contains(TOK_COLOR_PIN_EDITORIAL));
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
}
