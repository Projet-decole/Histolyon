import 'dart:convert';
import 'dart:io';

import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/features/carte/presentation/style_carte.dart';

String _hex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

/// Toutes les chaînes du style, à toute profondeur.
Iterable<String> _chaines(Object? v) sync* {
  if (v is String) yield v;
  if (v is List) {
    for (final e in v) {
      yield* _chaines(e);
    }
  }
  if (v is Map) {
    for (final e in v.values) {
      yield* _chaines(e);
    }
  }
}

void main() {
  const sources = (
    tuiles: 'pmtiles://file:///donnees/lyon.pmtiles',
    glyphes: 'asset://glyphes/{fontstack}/{range}.pbf',
  );
  final style = jsonDecode(styleCarte(sources)) as Map<String, dynamic>;

  test('#132 : le style ne contient que des couleurs des tokens', () {
    final tokens = {
      for (final c in [
        TOK_COLOR_FOND_PRINCIPAL,
        TOK_COLOR_FOND_SECONDAIRE,
        TOK_COLOR_FOND_TERTIAIRE,
        TOK_COLOR_BLANC_NARRATIF,
        TOK_COLOR_TEXTE_TERTIAIRE,
        TOK_COLOR_TEXTE_SECONDAIRE,
      ])
        _hex(c),
      // L'eau et la végétation : ces deux tokens posés sur le parchemin.
      for (final (c, alpha) in [
        (TOK_COLOR_FONCTIONNEL_INFO, 0.32),
        (TOK_COLOR_FONCTIONNEL_SUCCES, 0.22),
      ])
        _hex(
          Color.alphaBlend(
            c.withValues(alpha: alpha),
            TOK_COLOR_FOND_PRINCIPAL,
          ),
        ),
    };
    final couleurs = _chaines(style)
        .where((s) => s.startsWith('#') || s.startsWith('rgb'))
        .toSet();

    expect(couleurs, isNotEmpty);
    expect(couleurs.difference(tokens), isEmpty);
  });

  test(
    'le style lit les tuiles et les glyphes fournis, avec son attribution',
    () {
      final source = (style['sources'] as Map)['protomaps'] as Map;
      expect(source['url'], 'pmtiles://file:///donnees/lyon.pmtiles');
      expect(source['attribution'], contains('OpenStreetMap'));
      expect(style['glyphs'], 'asset://glyphes/{fontstack}/{range}.pbf');
    },
  );

  test("un seul style, sans paramètre d'époque (DEC-06)", () {
    expect(styleCarte(sources), styleCarte(sources));
    expect(jsonEncode(style), isNot(contains('epoque')));
  });

  test('les noms de rues et de quartiers sont affichés (CARTE.md R10)', () {
    final couches = [
      for (final c in style['layers'] as List) c as Map<String, dynamic>,
    ];
    final textes = couches.where((c) => c['type'] == 'symbol').toList();
    final sources = {for (final c in textes) c['source-layer']};

    expect(sources, containsAll(['roads', 'places']));
  });

  test('chaque police citée existe dans les ressources, en trois plages', () {
    final polices = <String>{
      for (final c in style['layers'] as List)
        if ((c as Map)['layout']?['text-font'] case final List f)
          ...f.cast<String>(),
    };

    expect(polices, isNotEmpty);
    for (final p in polices) {
      for (final plage in ['0-255', '256-511', '8192-8447']) {
        expect(
          File('assets/glyphes/$p/$plage.pbf').existsSync(),
          isTrue,
          reason: '$p $plage',
        );
      }
    }
  });
}
