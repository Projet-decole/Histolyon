import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/log/app_logger.dart';
import '../../../core/models/failure.dart';

part 'tuiles_repository.g.dart';

const _log = AppLogger('carte');

/// Fichier de tuiles de Lyon embarqué dans l'app (DEC-04, DEC-110). Il n'est
/// pas versionné (`*.pmtiles` ignoré) : il est produit par l'extraction
/// décrite dans DEC-110 (ticket des tuiles embarquées, #131).
const assetTuiles = 'assets/carte/lyon.pmtiles';

/// Fournit à MapLibre un chemin de fichier vers les tuiles embarquées.
///
/// MapLibre Native 13.5 (paquet `maplibre` 0.3.7) ne lit pas
/// `pmtiles://asset://` : on copie l'asset dans le stockage de l'app, puis la
/// carte lit `pmtiles://file://` (DEC-110). La copie est refaite seulement si
/// sa taille diffère de l'asset (copie interrompue ou tuiles mises à jour).
final class TuilesRepository {
  TuilesRepository({required this.chargerAsset, required this.dossierApp});

  final Future<ByteData> Function(String chemin) chargerAsset;
  final Future<Directory> Function() dossierApp;

  Future<Result<String>> cheminTuiles() async {
    try {
      final asset = await chargerAsset(assetTuiles);
      final dossier = await dossierApp();
      final copie = File('${dossier.path}/lyon.pmtiles');
      if (!copie.existsSync() || copie.lengthSync() != asset.lengthInBytes) {
        await copie.writeAsBytes(
          asset.buffer.asUint8List(asset.offsetInBytes, asset.lengthInBytes),
          flush: true,
        );
      }
      return Ok(copie.path);
    } catch (e, pile) {
      _log.erreur('tuiles de la carte indisponibles', e, pile);
      return Err(InconnueFailure('Tuiles de la carte indisponibles : $e'));
    }
  }
}

@riverpod
TuilesRepository tuilesRepository(Ref ref) => TuilesRepository(
  chargerAsset: rootBundle.load,
  dossierApp: getApplicationSupportDirectory,
);
