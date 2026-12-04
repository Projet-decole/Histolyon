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
    final resultat = await repository([1, 2, 3]).cheminTuiles();

    expect(resultat, isA<Ok<String>>());
    final chemin = (resultat as Ok<String>).value;
    expect(chemin, copie().path);
    expect(copie().readAsBytesSync(), [1, 2, 3]);
  });

  test(
    'lancement suivant : une copie de même taille est gardée telle quelle',
    () async {
      copie().writeAsBytesSync([9, 9, 9]);

      final resultat = await repository([1, 2, 3]).cheminTuiles();

      expect(resultat, isA<Ok<String>>());
      expect(copie().readAsBytesSync(), [9, 9, 9]);
    },
  );

  test('une copie de taille différente (interrompue, ou tuiles mises à jour) est remplacée', () async {
    copie().writeAsBytesSync([1, 2]);

    await repository([1, 2, 3, 4]).cheminTuiles();

    expect(copie().readAsBytesSync(), [1, 2, 3, 4]);
  });

  test(
    "fichier de tuiles absent de l'app : un échec, pas une exception",
    () async {
      final sansFichier = TuilesRepository(
        chargerAsset: (_) async => throw Exception('asset introuvable'),
        dossierApp: () async => dossier,
      );

      final resultat = await sansFichier.cheminTuiles();

      expect(resultat, isA<Err<String>>());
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

      expect(await sansDossier.cheminTuiles(), isA<Err<String>>());
    },
  );

  test('le fichier embarqué est lu une seule fois par lancement', () async {
    await repository([1, 2, 3]).cheminTuiles();
    expect(lectures, 1);
  });
}
