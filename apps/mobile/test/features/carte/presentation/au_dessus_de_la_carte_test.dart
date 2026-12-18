import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

import 'package:mobile/features/carte/domain/pins_visibles.dart';
import 'package:mobile/features/carte/presentation/apercu_pin.dart';
import 'package:mobile/features/carte/presentation/au_dessus_de_la_carte.dart';
import 'package:mobile/features/carte/presentation/panneau_apercu.dart';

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

// Sur le web, la carte MapLibre est un élément HTML sous le canevas
// Flutter : sans intercepteur, elle reçoit aussi les clics et les glissés
// faits sur l'aperçu ou le slider (#230).
void main() {
  testWidgets('sur le web, la surface arrête les gestes destinés à la carte', (
    tester,
  ) async {
    await tester.pumpWidget(
      const AuDessusDeLaCarte(web: true, child: SizedBox()),
    );

    expect(find.byType(PointerInterceptor), findsOneWidget);
  });

  testWidgets('sur Android, la surface est laissée telle quelle', (
    tester,
  ) async {
    await tester.pumpWidget(
      const AuDessusDeLaCarte(web: false, child: SizedBox()),
    );

    expect(find.byType(PointerInterceptor), findsNothing);
  });

  testWidgets("la feuille de l'aperçu est au-dessus de la carte", (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PanneauApercu(
            pin: _pin,
            onFermer: () {},
            onDeplier: (_) async {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.ancestor(
        of: find.byType(ApercuPin),
        matching: find.byType(AuDessusDeLaCarte),
      ),
      findsOneWidget,
    );
    // Le voile, lui, laisse passer le toucher vers la carte (R5, R6).
    expect(
      find.ancestor(
        of: find.byKey(const Key('voile-apercu')),
        matching: find.byType(AuDessusDeLaCarte),
      ),
      findsNothing,
    );
  });
}
