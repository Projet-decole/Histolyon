// Tests de `tools/tuiles.dart` (#131) : la commande d'extraction, la
// cohérence de l'emprise avec l'app, et une vraie extraction sur une petite
// emprise (réseau et outil `pmtiles` requis, sinon le test est sauté).

import 'dart:io';

import 'package:test/test.dart';

import '../../tools/tuiles.dart';

void main() {
  test("l'extraction vise l'emprise et le zoom max de DEC-110", () {
    final args = argumentsExtraction(
      source: 'https://build.protomaps.com/20261204.pmtiles',
      sortie: 'lyon.pmtiles',
    );

    expect(args, [
      'extract',
      'https://build.protomaps.com/20261204.pmtiles',
      'lyon.pmtiles',
      '--bbox=4.77,45.7,4.93,45.8',
      '--maxzoom=15',
    ]);
  });

  test("l'export quotidien de Protomaps est nommé par sa date", () {
    expect(
      urlExportQuotidien(DateTime.utc(2026, 12, 4)),
      'https://build.protomaps.com/20261204.pmtiles',
    );
  });

  test("l'emprise du script est celle de l'app (cadrage_carte.dart)", () {
    final app = File(
      'apps/mobile/lib/features/carte/domain/cadrage_carte.dart',
    ).readAsStringSync();
    double lire(String cle) => double.parse(
      RegExp('$cle: ([0-9.]+)').firstMatch(app)!.group(1)!,
    );

    expect(lire('longitudeWest'), empriseLyon.ouest);
    expect(lire('longitudeEast'), empriseLyon.est);
    expect(lire('latitudeSouth'), empriseLyon.sud);
    expect(lire('latitudeNorth'), empriseLyon.nord);
  });

  test('un fichier PMTiles v3 est reconnu, un autre non', () {
    expect(estUnPmtiles([...'PMTiles'.codeUnits, 3, 0, 0]), isTrue);
    expect(estUnPmtiles([...'PMTiles'.codeUnits, 2]), isFalse);
    expect(estUnPmtiles('<html>'.codeUnits), isFalse);
  });

  test(
    'le script extrait une petite emprise de test',
    () async {
      final dossier = Directory.systemTemp.createTempSync('tuiles_');
      addTearDown(() => dossier.deleteSync(recursive: true));
      final sortie = '${dossier.path}/petit.pmtiles';

      final resultat = await Process.run('dart', [
        'run',
        'tools/tuiles.dart',
        '--sortie=$sortie',
        // Place Bellecour seule, jusqu'au zoom 12 : quelques Ko.
        '--bbox=4.830,45.756,4.834,45.759',
        '--maxzoom=12',
      ]);

      expect(resultat.exitCode, 0, reason: '${resultat.stderr}');
      expect(estUnPmtiles(File(sortie).readAsBytesSync()), isTrue);
    },
    skip: cheminPmtiles() == null
        ? "outil pmtiles absent (voir l'en-tête de tools/tuiles.dart)"
        : null,
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
