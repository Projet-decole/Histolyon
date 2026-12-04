import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/session/session_providers.dart';
import 'package:mobile/features/carte/domain/frise_epoques.dart';
import 'package:mobile/features/carte/presentation/slider_epoques.dart';

/// Douze époques e0 à e11, de cent ans chacune.
final _frise = FriseEpoques(
  epoques: [
    for (var i = 0; i < 12; i++)
      EpoqueFrise(
        slug: 'e$i',
        libelle: 'Époque $i',
        borneDebut: i * 100,
        borneFin: (i + 1) * 100,
      ),
  ],
  periodes: const [],
);

/// Monte le slider resserré sur e5–e6 : la frise visible va de e4 à e7.
Future<ProviderContainer> _monter(
  WidgetTester tester, {
  PlageEpoques plage = (depuis: 'e5', jusqua: 'e6'),
}) async {
  final container = ProviderContainer();
  addTearDown(container.dispose);
  container.read(plageEpoquesSelectionProvider.notifier).definir(plage);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: SliderEpoques(frise: _frise),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

Offset _poignee(WidgetTester tester, int i) =>
    tester.getCenter(find.byKey(Key('poignee-$i')));

/// Indice de l'époque de fin de la plage partagée.
int _fin(ProviderContainer c) =>
    int.parse(c.read(plageEpoquesSelectionProvider)!.jusqua.substring(1));

int _debut(ProviderContainer c) =>
    int.parse(c.read(plageEpoquesSelectionProvider)!.depuis.substring(1));

/// Abscisse du bout droit du rail visible (la frise s'y arrête).
double _boutDroit(WidgetTester tester) {
  final rail = tester.getRect(find.byKey(const Key('rail-frise')));
  return rail.right - 24; // demi-zone de prise
}

void main() {
  group('dézoom (CAP-D1.2 R13, DEC-118)', () {
    testWidgets(
      'tenue près du bord, avant de le dépasser, la frise s’élargit',
      (tester) async {
        final container = await _monter(tester);
        final depart = _poignee(tester, 1);

        final geste = await tester.startGesture(depart);
        // Le doigt s'arrête à 10 px du bout du rail, sans le dépasser.
        await geste.moveTo(Offset(_boutDroit(tester) - 10, depart.dy));
        for (var i = 0; i < 60; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        await geste.up();
        await tester.pumpAndSettle();

        // Sans élargissement, la poignée se calerait sur e7, bord visible.
        expect(_fin(container), greaterThanOrEqualTo(9));
        expect(_debut(container), 5);
      },
    );

    testWidgets('au milieu du rail, la frise ne s’élargit pas', (tester) async {
      final container = await _monter(tester);
      final depart = _poignee(tester, 1);

      final geste = await tester.startGesture(depart);
      await geste.moveBy(const Offset(20, 0));
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      await geste.up();
      await tester.pumpAndSettle();

      expect(_fin(container), 6);
    });
  });

  group('lancer (DEC-118)', () {
    testWidgets('un lancer envoie la poignée loin et la frise dézoome', (
      tester,
    ) async {
      final container = await _monter(tester);

      await tester.flingFrom(_poignee(tester, 1), const Offset(60, 0), 2000);
      await tester.pumpAndSettle();

      // Glissée de 60 px sans élan, elle resterait sur e6.
      expect(_fin(container), greaterThanOrEqualTo(10));
      expect(_debut(container), 5);
      // La frise visible s'est élargie jusqu'à la nouvelle plage.
      final rail = tester.getRect(find.byKey(const Key('rail-frise')));
      expect(_poignee(tester, 1).dx, lessThanOrEqualTo(rail.right));
    });

    testWidgets('un lancer vers le début va aussi loin de ce côté', (
      tester,
    ) async {
      final container = await _monter(tester);

      await tester.flingFrom(_poignee(tester, 0), const Offset(-60, 0), 2000);
      await tester.pumpAndSettle();

      expect(_debut(container), lessThanOrEqualTo(1));
      expect(_fin(container), 6);
    });

    testWidgets('un glissé lent n’a pas d’élan', (tester) async {
      final container = await _monter(tester);

      await tester.flingFrom(_poignee(tester, 1), const Offset(60, 0), 300);
      await tester.pumpAndSettle();

      expect(_fin(container), 6);
    });

    testWidgets('lancée vers l’intérieur de la plage, elle a très peu d’élan', (
      tester,
    ) async {
      // Plage e3–e8 : la frise visible va de e2 à e9.
      final container = await _monter(
        tester,
        plage: (depuis: 'e3', jusqua: 'e8'),
      );

      await tester.flingFrom(_poignee(tester, 1), const Offset(-60, 0), 2000);
      await tester.pumpAndSettle();

      // Avec l'élan d'un lancer vers l'extérieur, elle traverserait toute
      // la plage ; ici elle recule d'une ou deux époques.
      expect(_debut(container), 3);
      expect(_fin(container), inInclusiveRange(5, 7));
    });

    testWidgets('lancée vers l’intérieur, elle ne dépasse pas l’autre', (
      tester,
    ) async {
      final container = await _monter(tester);

      await tester.flingFrom(_poignee(tester, 1), const Offset(-60, 0), 4000);
      await tester.pumpAndSettle();

      expect(_debut(container), 5);
      expect(_fin(container), 5);
    });
  });
}
