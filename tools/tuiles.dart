// Fond de carte de Lyon embarqué dans l'app (#131, DEC-06, DEC-110).
//
// Produit `apps/mobile/assets/carte/lyon.pmtiles` (ignoré par git) : un
// extrait du dernier export quotidien de Protomaps, sur l'emprise du MVP et
// jusqu'au zoom 15. L'outil ne télécharge que les tuiles de l'emprise
// (environ 16 Mo), pas le planisphère.
//
// Exige l'outil `pmtiles` (protomaps/go-pmtiles, version de DEC-110) : sur
// le PATH, dans la variable `PMTILES`, ou dans `~/APP/pmtiles/pmtiles`.
// Installation : archive `go-pmtiles_<version>_Linux_x86_64.tar.gz` de la
// page des versions de github.com/protomaps/go-pmtiles.
//
// Usage :
//   dart run tools/tuiles.dart                  # extrait de Lyon
//   dart run tools/tuiles.dart --source=<url>   # un export précis
//   dart run tools/tuiles.dart --sortie=<f> --bbox=o,s,e,n --maxzoom=12
//
// L'emprise doit rester celle de l'app (`empriseTuiles` dans
// `apps/mobile/lib/features/carte/domain/cadrage_carte.dart`) : un test le
// vérifie.

import 'dart:io';

/// Emprise du MVP (DEC-06, provisoire : QO-802).
const empriseLyon = (ouest: 4.77, sud: 45.70, est: 4.93, nord: 45.80);

/// Zoom maximal de l'extrait (DEC-110) ; MapLibre agrandit au-delà.
const zoomMaxLyon = 15;

const sortieLyon = 'apps/mobile/assets/carte/lyon.pmtiles';

String _bbox(({double ouest, double sud, double est, double nord}) e) =>
    '${e.ouest},${e.sud},${e.est},${e.nord}';

/// Arguments de `pmtiles extract`.
List<String> argumentsExtraction({
  required String source,
  required String sortie,
  String? bbox,
  int zoomMax = zoomMaxLyon,
}) => [
  'extract',
  source,
  sortie,
  '--bbox=${bbox ?? _bbox(empriseLyon)}',
  '--maxzoom=$zoomMax',
];

/// L'export quotidien de Protomaps du [jour].
String urlExportQuotidien(DateTime jour) {
  String deux(int n) => n.toString().padLeft(2, '0');
  return 'https://build.protomaps.com/'
      '${jour.year}${deux(jour.month)}${deux(jour.day)}.pmtiles';
}

/// En-tête d'un PMTiles version 3 : « PMTiles » puis l'octet 3.
bool estUnPmtiles(List<int> octets) =>
    octets.length > 7 &&
    String.fromCharCodes(octets.take(7)) == 'PMTiles' &&
    octets[7] == 3;

/// Chemin de l'outil `pmtiles`, ou `null` s'il est introuvable.
String? cheminPmtiles() {
  final variable = Platform.environment['PMTILES'];
  if (variable != null && File(variable).existsSync()) return variable;
  final maison = Platform.environment['HOME'];
  final app = '$maison/APP/pmtiles/pmtiles';
  if (maison != null && File(app).existsSync()) return app;
  final quiEst = Process.runSync('which', ['pmtiles']);
  final chemin = '${quiEst.stdout}'.trim();
  return quiEst.exitCode == 0 && chemin.isNotEmpty ? chemin : null;
}

/// Le plus récent export quotidien publié, en remontant jusqu'à 10 jours.
Future<String> dernierExport() async {
  final client = HttpClient();
  try {
    final aujourdhui = DateTime.now().toUtc();
    for (var i = 0; i < 10; i++) {
      final url = urlExportQuotidien(aujourdhui.subtract(Duration(days: i)));
      final requete = await client.headUrl(Uri.parse(url));
      final reponse = await requete.close();
      await reponse.drain<void>();
      if (reponse.statusCode == 200) return url;
    }
  } finally {
    client.close();
  }
  throw StateError('aucun export Protomaps trouvé sur les 10 derniers jours');
}

String? _option(List<String> args, String nom) {
  for (final a in args) {
    if (a.startsWith('--$nom=')) return a.substring(nom.length + 3);
  }
  return null;
}

Future<void> main(List<String> args) async {
  final outil = cheminPmtiles();
  if (outil == null) {
    stderr.writeln(
      'Outil pmtiles introuvable : voir l\'en-tête de tools/tuiles.dart.',
    );
    exit(2);
  }
  final source = _option(args, 'source') ?? await dernierExport();
  final sortie = _option(args, 'sortie') ?? sortieLyon;
  final zoom = int.parse(_option(args, 'maxzoom') ?? '$zoomMaxLyon');
  File(sortie).parent.createSync(recursive: true);
  stdout.writeln('Extrait de $source vers $sortie');
  final resultat = await Process.run(
    outil,
    argumentsExtraction(
      source: source,
      sortie: sortie,
      bbox: _option(args, 'bbox'),
      zoomMax: zoom,
    ),
  );
  stdout.write(resultat.stdout);
  stderr.write(resultat.stderr);
  if (resultat.exitCode != 0) exit(resultat.exitCode);
  final fichier = File(sortie);
  final entete = fichier.openSync()..setPositionSync(0);
  final octets = entete.readSync(8);
  entete.closeSync();
  if (!estUnPmtiles(octets)) {
    stderr.writeln('$sortie n\'est pas un PMTiles v3.');
    exit(1);
  }
  final mo = (fichier.lengthSync() / 1e6).toStringAsFixed(1);
  stdout.writeln('OK : $sortie ($mo Mo). Source : $source');
}
