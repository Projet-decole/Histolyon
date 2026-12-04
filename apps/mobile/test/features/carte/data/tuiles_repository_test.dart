import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/models/failure.dart';
import 'package:mobile/features/carte/data/tuiles_repository.dart';

ByteData _octets(List<int> valeurs) =>
    ByteData.sublistView(Uint8List.fromList(valeurs));

void main() {
  late Directory dossier;
  late int lectures;

  setUp(() {
    dossier = Directory.systemTemp.createTempSync('tuiles_test');
    lectures = 0;
  });
  tearDown(() => dossier.deleteSync(recursive: true));

  TuilesRepository repository(List<int> contenuAsset) => TuilesRepository(
    chargerAsset: (chemin) async {
      lectures++;
      expect(chemin, assetTuiles);
      return _octets(contenuAsset);
    },
    dossierApp: () async => dossier,
  );

  File copie() => File('${dossier.path}/lyon.pmtiles');

  test("premier lancement : le fichier embarqué est copié dans le stockage de l'app", () async {
    final resultat = await repository([1, 2, 3]).sourcesCarte();

    expect(resultat, isA<Ok<SourcesCarte>>());
    final sources = (resultat as Ok<SourcesCarte>).value;
    expect(sources.tuiles, 'pmtiles://file://${copie().path}');
    expect(copie().readAsBytesSync(), [1, 2, 3]);
  });

  test(
    'lancement suivant : une copie de même taille est gardée telle quelle',
    () async {
      copie().writeAsBytesSync([9, 9, 9]);

      final resultat = await repository([1, 2, 3]).sourcesCarte();

      expect(resultat, isA<Ok<SourcesCarte>>());
      expect(copie().readAsBytesSync(), [9, 9, 9]);
    },
  );

  test('une copie de taille différente (interrompue, ou tuiles mises à jour) est remplacée', () async {
    copie().writeAsBytesSync([1, 2]);

    await repository([1, 2, 3, 4]).sourcesCarte();

    expect(copie().readAsBytesSync(), [1, 2, 3, 4]);
  });

  test(
    "fichier de tuiles absent de l'app : un échec, pas une exception",
    () async {
      final sansFichier = TuilesRepository(
        chargerAsset: (_) async => throw Exception('asset introuvable'),
        dossierApp: () async => dossier,
      );

      final resultat = await sansFichier.sourcesCarte();

      expect(resultat, isA<Err<SourcesCarte>>());
      expect(copie().existsSync(), isFalse);
    },
  );

  test(
    "stockage de l'app indisponible : un échec, pas une exception",
    () async {
      final sansDossier = TuilesRepository(
        chargerAsset: (_) async => _octets([1]),
        dossierApp: () async => throw const FileSystemException('refusé'),
      );

      expect(await sansDossier.sourcesCarte(), isA<Err<SourcesCarte>>());
    },
  );

  test('le fichier embarqué est lu une seule fois par lancement', () async {
    await repository([1, 2, 3]).sourcesCarte();
    expect(lectures, 1);
  });

  test("sur Android, les glyphes sont lus dans l'APK (DEC-110)", () async {
    final resultat = await repository([1]).sourcesCarte();

    expect(
      (resultat as Ok<SourcesCarte>).value.glyphes,
      'asset://flutter_assets/assets/glyphes/{fontstack}/{range}.pbf',
    );
  });

  group('sur le web (DEC-119)', () {
    TuilesRepository web(String adressePage) => TuilesRepository(
      chargerAsset: (_) async {
        lectures++;
        return _octets([1]);
      },
      dossierApp: () async => throw const FileSystemException('pas de disque'),
      web: true,
      adressePage: () => Uri.parse(adressePage),
    );

    test('tuiles et glyphes sont lus par URL, sans copie', () async {
      final resultat = await web('https://projet-decole.github.io/Histolyon/')
          .sourcesCarte();

      final sources = (resultat as Ok<SourcesCarte>).value;
      expect(
        sources.tuiles,
        'pmtiles://https://projet-decole.github.io/Histolyon/assets/assets/carte/lyon.pmtiles',
      );
      expect(
        sources.glyphes,
        'https://projet-decole.github.io/Histolyon/assets/assets/glyphes/{fontstack}/{range}.pbf',
      );
      expect(lectures, 0);
    });

    test("l'URL ne dépend pas de l'écran ouvert dans la page", () async {
      final resultat = await web(
        'https://projet-decole.github.io/Histolyon/#/pin/place-des-terreaux',
      ).sourcesCarte();

      expect(
        (resultat as Ok<SourcesCarte>).value.tuiles,
        'pmtiles://https://projet-decole.github.io/Histolyon/assets/assets/carte/lyon.pmtiles',
      );
    });
  });
}
