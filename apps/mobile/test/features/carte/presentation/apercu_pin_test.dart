import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:mobile/core/icones/icone.dart';
import 'package:mobile/core/router/route_names.dart';
import 'package:mobile/features/carte/domain/pins_visibles.dart';
import 'package:mobile/features/carte/presentation/apercu_pin.dart';

const _pin = PinCarte(
  slug: 'cour-des-voraces',
  titre: 'La Cour des Voraces',
  categorie: 'Architecture',
  categorieSlug: 'architecture',
  epoques: ['xixe_siecle'],
  epoqueLibelles: ['XIXe siècle'],
  teaser: 'Tu pousses la porte, place Colbert.',
  lat: 45.7706,
  lon: 4.8298,
);

Future<({List<String> ouverts, List<int> fermetures})> _monter(
  WidgetTester tester,
) async {
  final ouverts = <String>[];
  final fermetures = <int>[];
  final routeur = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: ApercuPin(pin: _pin, onFermer: () => fermetures.add(1)),
          ),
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
  return (ouverts: ouverts, fermetures: fermetures);
}

void main() {
  testWidgets('CF1 : titre, catégorie, époque, teaser et bouton (R3)', (
    tester,
  ) async {
    await _monter(tester);

    expect(find.text('La Cour des Voraces'), findsOneWidget);
    expect(find.text('Architecture'), findsOneWidget);
    expect(find.text('XIXe siècle'), findsOneWidget);
    expect(find.text('Tu pousses la porte, place Colbert.'), findsOneWidget);
    expect(find.text('Voir le récit'), findsOneWidget);
    final icone = tester.widget<IconeApp>(find.byType(IconeApp));
    expect(icone.icone, Icone.catArchitecture);
  });

  testWidgets('CF4 : « Voir le récit » ouvre la fiche du pin', (tester) async {
    final suivi = await _monter(tester);

    await tester.tap(find.text('Voir le récit'));
    await tester.pumpAndSettle();

    expect(suivi.ouverts, ['cour-des-voraces']);
  });

  testWidgets("R5 : la poignée ferme l'aperçu, avec un nom accessible", (
    tester,
  ) async {
    final suivi = await _monter(tester);

    await tester.tap(find.bySemanticsLabel("Fermer l'aperçu"));
    await tester.pump();

    expect(suivi.fermetures, [1]);
  });

  testWidgets("R5 : glisser l'aperçu vers le bas le ferme", (tester) async {
    final suivi = await _monter(tester);

    await tester.drag(find.byType(ApercuPin), const Offset(0, 200));
    await tester.pump();

    expect(suivi.fermetures, [1]);
  });
}
