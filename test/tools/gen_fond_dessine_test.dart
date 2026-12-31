import 'dart:typed_data';

import 'package:test/test.dart';

import '../../tools/gen_fond_dessine.dart';
import '../../tools/pmtiles.dart';

void main() {
  test('identifiantTuile suit la courbe de Hilbert de la spécification', () {
    expect(identifiantTuile(0, 0, 0), 0);
    expect(identifiantTuile(1, 0, 0), 1);
    expect(identifiantTuile(1, 0, 1), 2);
    expect(identifiantTuile(1, 1, 1), 3);
    expect(identifiantTuile(1, 1, 0), 4);
    expect(identifiantTuile(2, 0, 0), 5);
    // Tous les rangs d'un niveau sont pris, une fois chacun.
    final rangs = {
      for (var x = 0; x < 8; x++)
        for (var y = 0; y < 8; y++) identifiantTuile(3, x, y),
    };
    expect(rangs, {for (var i = 21; i < 85; i++) i});
  });

  test('decoderTuile lit une couche, ses attributs et sa ligne', () {
    // Couche « roads » : une ligne (2,2) → (2,10) → (10,10), kind=path
    // (l'exemple de géométrie de la spécification des tuiles vectorielles).
    final objet = [
      ...[18, 2, 0, 0], // attributs
      ...[24, 2], // ligne
      ...[34, 8, 9, 4, 4, 18, 0, 16, 16, 0],
    ];
    final couche = [
      ...[10, 5, ...'roads'.codeUnits],
      ...[18, objet.length, ...objet],
      ...[26, 4, ...'kind'.codeUnits],
      ...[34, 6, 10, 4, ...'path'.codeUnits],
      ...[40, 0x80, 0x20], // étendue 4096
    ];
    final tuile = decoderTuile(
      Uint8List.fromList([26, couche.length, ...couche]),
    );
    final lue = tuile['roads']!;
    expect(lue.etendue, 4096);
    expect(lue.objets.single.type, typeLigne);
    expect(lue.objets.single.attributs, {'kind': 'path'});
    expect(lue.objets.single.lignes, [
      [(2, 2), (2, 10), (10, 10)],
    ]);
  });

  test('pointsDuContenu rend les lieux et les chemins, en (lon, lat)', () {
    expect(
      pointsDuContenu({
        'pins': [
          {
            'localisation': {'lat': 45.7, 'lon': 4.8},
          },
        ],
        'parcours': [
          {
            'etapes': [
              {'pin': 'a'},
              {
                'trace_depuis_precedente': [
                  [4.81, 45.71],
                ],
              },
            ],
          },
        ],
      }),
      [(4.8, 45.7), (4.81, 45.71)],
    );
  });
}
