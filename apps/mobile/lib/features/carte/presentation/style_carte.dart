import 'dart:convert';

import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/painting.dart';

import '../../../core/carte_dessinee/carte_dessinee.dart' show texteAttribution;

/// Couleur d'un token au format du style MapLibre (`#rrggbb`).
String _hex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

/// [c] posé à l'opacité [alpha] sur le parchemin, en couleur pleine : là où deux
/// polygones des tuiles se recouvrent, une transparence ferait une tache.
Color _surParchemin(Color c, double alpha) =>
    Color.alphaBlend(c.withValues(alpha: alpha), TOK_COLOR_FOND_PRINCIPAL);

/// Nom affiché : le nom français s'il existe, sinon le nom local.
const _nom = [
  'coalesce',
  ['get', 'name:fr'],
  ['get', 'name'],
];

/// Natures d'occupation du sol dessinées en végétation (schéma Protomaps).
const _vegetation = [
  'park',
  'garden',
  'grass',
  'forest',
  'wood',
  'meadow',
  'cemetery',
  'golf_course',
  'nature_reserve',
  'recreation_ground',
  'playground',
];

/// Largeur d'une voie selon le zoom : fine en vue d'ensemble, pleine dans la
/// rue.
List<Object> _largeur(double a12, double a18) => [
  'interpolate',
  ['exponential', 1.6],
  ['zoom'],
  12,
  a12,
  18,
  a18,
];

/// Une famille de voies, avec un liseré dessous pour se détacher du sol.
List<Map<String, Object>> _voies(
  String id,
  List<String> natures,
  double a12,
  double a18,
) {
  final filtre = [
    'match',
    ['get', 'kind'],
    natures,
    true,
    false,
  ];
  return [
    {
      'id': '$id-lisere',
      'type': 'line',
      'source': 'protomaps',
      'source-layer': 'roads',
      'filter': filtre,
      'layout': {'line-cap': 'round', 'line-join': 'round'},
      'paint': {
        'line-color': _hex(TOK_COLOR_FOND_TERTIAIRE),
        'line-width': _largeur(a12 + 1, a18 + 3),
      },
    },
    {
      'id': id,
      'type': 'line',
      'source': 'protomaps',
      'source-layer': 'roads',
      'filter': filtre,
      'layout': {'line-cap': 'round', 'line-join': 'round'},
      'paint': {
        'line-color': _hex(TOK_COLOR_BLANC_NARRATIF),
        'line-width': _largeur(a12, a18),
      },
    },
  ];
}

/// Le fond de carte aux couleurs de la charte (CAP-D1.3, #132) : un seul
/// style pour toutes les époques (DEC-06), parchemin, eau et végétation
/// adoucies, rues claires. Toutes les couleurs viennent des tokens ; l'eau et
/// la végétation sont le bleu et le vert fonctionnels posés en transparence
/// sur le parchemin, faute de token de carte dédié. Noms de rues et de
/// quartiers en Noto Sans (glyphes embarqués, `assets/glyphes/`, licence
/// OFL), lisibles sur un halo parchemin (CARTE.md R10).
///
/// Les adresses des tuiles et des glyphes viennent de la plateforme (fichier
/// local sur Android, URL sur le web, DEC-119).
String styleCarte(({String tuiles, String glyphes}) sources) => jsonEncode({
  'version': 8,
  'glyphs': sources.glyphes,
  'sources': {
    'protomaps': {
      'type': 'vector',
      'url': sources.tuiles,
      'attribution': texteAttribution,
    },
  },
  'layers': [
    {
      'id': 'fond',
      'type': 'background',
      'paint': {'background-color': _hex(TOK_COLOR_FOND_PRINCIPAL)},
    },
    {
      'id': 'eau',
      'type': 'fill',
      'source': 'protomaps',
      'source-layer': 'water',
      'paint': {
        'fill-color': _hex(_surParchemin(TOK_COLOR_FONCTIONNEL_INFO, 0.32)),
      },
    },
    // Masque du sol : l'extrait de tuiles contient des polygones d'eau mal
    // formés (grands triangles hors des rivières, à corriger avec #131).
    // Peindre toute l'occupation du sol en parchemin opaque par-dessus l'eau
    // les cache là où la ville est décrite.
    {
      'id': 'sol',
      'type': 'fill',
      'source': 'protomaps',
      'source-layer': 'landuse',
      'paint': {'fill-color': _hex(TOK_COLOR_FOND_PRINCIPAL)},
    },
    {
      'id': 'vegetation',
      'type': 'fill',
      'source': 'protomaps',
      'source-layer': 'landuse',
      'filter': [
        'match',
        ['get', 'kind'],
        _vegetation,
        true,
        false,
      ],
      'paint': {
        'fill-color': _hex(_surParchemin(TOK_COLOR_FONCTIONNEL_SUCCES, 0.22)),
      },
    },
    {
      'id': 'batiments',
      'type': 'fill',
      'source': 'protomaps',
      'source-layer': 'buildings',
      'minzoom': 14,
      'paint': {
        'fill-color': _hex(TOK_COLOR_FOND_SECONDAIRE),
        'fill-outline-color': _hex(TOK_COLOR_FOND_TERTIAIRE),
        'fill-opacity': [
          'interpolate',
          ['linear'],
          ['zoom'],
          14,
          0,
          15,
          1,
        ],
      },
    },
    ..._voies('voies-mineures', ['minor_road', 'other'], 0.4, 9),
    ..._voies(
      'voies-majeures',
      ['major_road', 'highway', 'medium_road'],
      1.2,
      16,
    ),
    {
      'id': 'chemins',
      'type': 'line',
      'source': 'protomaps',
      'source-layer': 'roads',
      'minzoom': 15,
      'filter': [
        '==',
        ['get', 'kind'],
        'path',
      ],
      'paint': {
        'line-color': _hex(TOK_COLOR_TEXTE_TERTIAIRE),
        'line-width': 1,
        'line-dasharray': [2, 2],
        'line-opacity': 0.5,
      },
    },
    // Noms de rues, le long des voies, de près.
    {
      'id': 'noms-rues',
      'type': 'symbol',
      'source': 'protomaps',
      'source-layer': 'roads',
      'minzoom': 14,
      'filter': [
        'match',
        ['get', 'kind'],
        ['major_road', 'minor_road', 'medium_road'],
        true,
        false,
      ],
      'layout': {
        'symbol-placement': 'line',
        'text-field': _nom,
        'text-font': ['noto-sans-regular'],
        'text-size': [
          'interpolate',
          ['linear'],
          ['zoom'],
          14,
          10,
          18,
          14,
        ],
        'text-max-angle': 30,
      },
      'paint': {
        'text-color': _hex(TOK_COLOR_TEXTE_TERTIAIRE),
        'text-halo-color': _hex(TOK_COLOR_FOND_PRINCIPAL),
        'text-halo-width': 1.5,
      },
    },
    // Noms de quartiers, en bas de casse (DEC-124).
    {
      'id': 'noms-quartiers',
      'type': 'symbol',
      'source': 'protomaps',
      'source-layer': 'places',
      'minzoom': 12,
      // Les quartiers seuls : arrondissements et ville chargeraient la vue
      // d'ensemble et passeraient sous les pins.
      // Protomaps classe aussi les arrondissements en quartiers : écartés.
      'filter': [
        'all',
        [
          '==',
          ['get', 'kind'],
          'neighbourhood',
        ],
        [
          '!',
          [
            'in',
            'rrondissement',
            ['get', 'name'],
          ],
        ],
      ],
      'layout': {
        'text-field': _nom,
        'text-font': ['noto-sans-medium'],
        'text-size': [
          'interpolate',
          ['linear'],
          ['zoom'],
          12,
          10,
          16,
          14,
        ],
        'text-max-width': 8,
        // De l'air autour de chaque nom : MapLibre tait ceux qui se
        // gêneraient.
        'text-padding': 24,
      },
      'paint': {
        'text-color': _hex(TOK_COLOR_TEXTE_SECONDAIRE),
        'text-halo-color': _hex(TOK_COLOR_FOND_PRINCIPAL),
        'text-halo-width': 2,
        'text-opacity': 0.75,
      },
    },
  ],
});
