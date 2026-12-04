import 'dart:convert';

import 'attribution_carte.dart';

/// Style **provisoire** du fond de carte : celui du spike (DEC-110), minimal
/// (eau, parcs, bâtiments, routes, sans libellés). Il est isolé ici pour être
/// remplacé en entier par le style aux couleurs de la charte (#132, CAP-D1.3),
/// qui tirera ses couleurs de `design_tokens` : d'ici là, ses couleurs sont
/// celles du spike et ne sont pas des tokens.
String styleProvisoire(String cheminTuiles) => jsonEncode({
  'version': 8,
  'sources': {
    'protomaps': {
      'type': 'vector',
      'url': 'pmtiles://file://$cheminTuiles',
      'attribution': texteAttribution,
    },
  },
  'layers': [
    {
      'id': 'fond',
      'type': 'background',
      'paint': {'background-color': '#f2efe9'},
    },
    {
      'id': 'eau',
      'type': 'fill',
      'source': 'protomaps',
      'source-layer': 'water',
      'paint': {'fill-color': '#a7c7e7'},
    },
    {
      'id': 'parcs',
      'type': 'fill',
      'source': 'protomaps',
      'source-layer': 'landuse',
      'paint': {'fill-color': '#cfe3c0'},
    },
    {
      'id': 'batiments',
      'type': 'fill',
      'source': 'protomaps',
      'source-layer': 'buildings',
      'paint': {'fill-color': '#d9d2c5'},
    },
    {
      'id': 'routes',
      'type': 'line',
      'source': 'protomaps',
      'source-layer': 'roads',
      'paint': {'line-color': '#ffffff', 'line-width': 1.5},
    },
  ],
});
