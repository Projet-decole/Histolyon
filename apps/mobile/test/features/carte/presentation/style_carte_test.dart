import 'dart:convert';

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
  final style =
      jsonDecode(styleCarte('/donnees/lyon.pmtiles')) as Map<String, dynamic>;

  test('#132 : le style ne contient que des couleurs des tokens', () {
    final tokens = {
      for (final c in [
        TOK_COLOR_FOND_PRINCIPAL,
        TOK_COLOR_FOND_SECONDAIRE,
        TOK_COLOR_FOND_TERTIAIRE,
        TOK_COLOR_BLANC_NARRATIF,
        TOK_COLOR_FONCTIONNEL_INFO,
        TOK_COLOR_FONCTIONNEL_SUCCES,
        TOK_COLOR_TEXTE_TERTIAIRE,
      ])
        _hex(c),
    };
    final couleurs = _chaines(style)
        .where((s) => s.startsWith('#') || s.startsWith('rgb'))
        .toSet();

    expect(couleurs, isNotEmpty);
    expect(couleurs.difference(tokens), isEmpty);
  });

  test('le style lit le fichier de tuiles local, avec son attribution', () {
    final source = (style['sources'] as Map)['protomaps'] as Map;
    expect(source['url'], 'pmtiles://file:///donnees/lyon.pmtiles');
    expect(source['attribution'], contains('OpenStreetMap'));
  });

  test("un seul style, sans paramètre d'époque (DEC-06)", () {
    expect(styleCarte('/a'), styleCarte('/a'));
    expect(jsonEncode(style), isNot(contains('epoque')));
  });
}
