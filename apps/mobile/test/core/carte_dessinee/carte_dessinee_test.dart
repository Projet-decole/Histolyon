import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/carte_dessinee/carte_dessinee.dart';
import 'package:mobile/core/carte_dessinee/fond_dessine.dart';
import 'package:mobile/core/carte_dessinee/goutte_pin.dart';
import 'package:mobile/core/trace/projection.dart';

const _terreaux = (lat: 45.7676, lon: 4.8339);
const _fourviere = (lat: 45.7623, lon: 4.8226);

void main() {
  late final fond = FondDessine.depuisJson(
    File(cheminFondDessine).readAsStringSync(),
  );

  test('le dessin couvre tous les lieux et tous les chemins du contenu ; '
      'sinon, relancer tools/gen_fond_dessine.dart', () {
    final contenu = jsonDecode(
      File('assets/contenu/contenu.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final points = <PointTrace>[
      for (final p in contenu['pins'] as List)
        if ((p as Map)['localisation'] case final Map l)
          (
            lat: (l['lat'] as num).toDouble(),
            lon: (l['lon'] as num).toDouble(),
          ),
      for (final p in contenu['parcours'] as List)
        for (final e in (p as Map)['etapes'] as List)
          for (final c
              in (e as Map)['trace_depuis_precedente'] as List? ?? const [])
            (
              lat: ((c as List)[1] as num).toDouble(),
              lon: (c[0] as num).toDouble(),
            ),
    ];
    expect(points, isNotEmpty);
    // Une marge : le dessin ne s'arrête pas au ras d'un lieu.
    final zone = fond.zone.deflate(1000);
    for (final p in points) {
      expect(zone.contains(fond.placer(p)), isTrue, reason: '$p');
    }
  });

  test('le fond a de l’eau, des parcs, des bâtiments, des rues et des noms '
      'de quartiers', () {
    for (final couche in [
      'eau',
      'sol',
      'vegetation',
      'batiments',
      'voies_mineures',
      'voies_majeures',
    ]) {
      expect(fond.couches[couche], isNotEmpty, reason: couche);
    }
    expect(fond.noms.map((n) => n.nom), contains('Terreaux'));
  });

  test('une rue bien droite n’est pas écartée du cadre', () {
    const rue = (
      points: [Offset(0, 5), Offset(10, 5)],
      cadre: Rect.fromLTRB(0, 5, 10, 5),
    );
    final droit = FondDessine(
      echelle: 1,
      origine: Offset.zero,
      zone: Rect.largest,
      couches: const {
        'voies': [rue],
      },
      noms: const [],
    );
    final chemin = droit.chemin(
      'voies',
      const Rect.fromLTWH(0, 0, 10, 10),
      ferme: false,
    );
    expect(chemin.computeMetrics(), isNotEmpty);
  });

  for (final taille in const [
    Size(393, 282),
    Size(361, 270),
    Size(1200, 300),
  ]) {
    test('sur $taille, chaque goutte tient hors des marges', () {
      const marges = EdgeInsets.only(top: 30);
      final vue = VueDessin.cadrer([_terreaux, _fourviere], taille, marges);
      final libre = marges.deflateRect(Offset.zero & taille);
      for (final p in [_terreaux, _fourviere]) {
        final goutte = cadreGoutte(vue.placer(p), 1);
        expect(libre.contains(goutte.topLeft), isTrue);
        expect(libre.contains(goutte.bottomRight), isTrue);
      }
    });
  }

  test('un seul lieu : ses rues, au milieu', () {
    final vue = VueDessin.cadrer(
      [_terreaux],
      const Size(393, 240),
      EdgeInsets.zero,
    );
    expect(vue.placer(_terreaux).dx, closeTo(196.5, 0.1));
    expect(vue.zoom, inInclusiveRange(15, 17));
  });

  testWidgets('le fond se dessine, avec son attribution', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [fondDessineProvider.overrideWith((_) async => fond)],
        child: MaterialApp(
          home: CarteDessinee(
            libelle: 'Carte du trajet, 2 étapes',
            cadrage: const [_terreaux, _fourviere],
            segments: const [
              [_terreaux, _fourviere],
            ],
            reperes: [
              for (final (i, p) in [_terreaux, _fourviere].indexed)
                (
                  lieu: p,
                  pleine: i == 0,
                  grande: false,
                  signe: signeNumero(i + 1),
                ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final ui.Image image = tester
        .widget<RawImage>(find.byType(RawImage))
        .image!;
    expect(image.width, 2400);
    expect(find.byType(GouttePin), findsNWidgets(2));
    expect(find.text(texteAttribution), findsOneWidget);
    expect(find.bySemanticsLabel('Carte du trajet, 2 étapes'), findsOneWidget);
  });

  testWidgets('fond illisible : le tracé et les gouttes restent', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          fondDessineProvider.overrideWith(
            (_) => Future.error(const FormatException('illisible')),
          ),
        ],
        child: MaterialApp(
          home: CarteDessinee(
            libelle: 'Carte',
            cadrage: const [_terreaux],
            reperes: [
              (
                lieu: _terreaux,
                pleine: true,
                grande: true,
                signe: signeNumero(1),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(RawImage), findsNothing);
    expect(find.text('1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
