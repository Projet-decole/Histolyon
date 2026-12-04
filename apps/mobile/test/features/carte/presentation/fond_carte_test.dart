import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/models/failure.dart';
import 'package:mobile/features/carte/data/tuiles_repository.dart';
import 'package:mobile/features/carte/domain/tuiles_carte.dart';
import 'package:mobile/features/carte/presentation/fond_carte.dart';

// MapLibre est une vue native : elle ne s'instancie pas dans un test de
// widget. Le constructeur de la carte est donc remplacé par un faux, qui
// garde le style reçu.
void main() {
  late List<String> stylesRecus;

  setUp(() => stylesRecus = []);

  Widget fauxConstructeur(String style) {
    stylesRecus.add(style);
    return const Text('carte factice');
  }

  Future<void> monter(
    WidgetTester tester,
    Future<SourcesCarte> Function() sources,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sourcesCarteProvider.overrideWith((ref) => sources())],
        child: MaterialApp(home: FondCarte(constructeur: fauxConstructeur)),
      ),
    );
    await tester.pump();
  }

  testWidgets('tuiles prêtes : la carte lit le fichier de tuiles local', (
    tester,
  ) async {
    await monter(
      tester,
      () async => (
        tuiles: 'pmtiles://file:///donnees/lyon.pmtiles',
        glyphes: 'asset://glyphes/{fontstack}/{range}.pbf',
      ),
    );

    expect(find.text('carte factice'), findsOneWidget);
    expect(stylesRecus, isNotEmpty);
    final style = jsonDecode(stylesRecus.last) as Map<String, dynamic>;
    expect(style['version'], 8);
    expect(
      jsonEncode(style['sources']),
      contains('pmtiles://file:///donnees/lyon.pmtiles'),
    );
  });

  testWidgets('tuiles indisponibles : un message, et aucune carte', (
    tester,
  ) async {
    await monter(
      tester,
      () => Future.error(const InconnueFailure('asset introuvable')),
    );

    expect(find.text('Le fond de carte est indisponible.'), findsOneWidget);
    expect(stylesRecus, isEmpty);
  });

  testWidgets('pendant la copie des tuiles : ni carte, ni message', (
    tester,
  ) async {
    await monter(tester, () => Completer<SourcesCarte>().future);

    expect(find.text('carte factice'), findsNothing);
    expect(find.text('Le fond de carte est indisponible.'), findsNothing);
  });
}
