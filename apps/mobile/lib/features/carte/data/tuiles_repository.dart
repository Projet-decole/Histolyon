import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/log/app_logger.dart';
import '../../../core/models/failure.dart';

part 'tuiles_repository.g.dart';

const _log = AppLogger('carte');

/// Fichier de tuiles de Lyon embarqué dans l'app (DEC-04, DEC-110). Il n'est
/// pas versionné (`*.pmtiles` ignoré) : il est produit par
/// `dart run tools/tuiles.dart` (#131, DEC-110).
const assetTuiles = 'assets/carte/lyon.pmtiles';

/// Les deux adresses que le style de carte lit : le fichier de tuiles
/// (`pmtiles://…`) et les glyphes des noms de rues (`…/{fontstack}/{range}.pbf`).
typedef SourcesCarte = ({String tuiles, String glyphes});

/// Glyphes lus dans l'APK, hors ligne. DETTE-IOS: le schéma asset:// est
/// celui de MapLibre Android ; sur iOS, les ressources sont ailleurs.
const glyphesAndroid =
    'asset://flutter_assets/assets/glyphes/{fontstack}/{range}.pbf';

/// Fournit à MapLibre les adresses des tuiles et des glyphes embarqués.
///
/// MapLibre Native 13.5 (paquet `maplibre` 0.3.7) ne lit pas
/// `pmtiles://asset://` : on copie l'asset dans le stockage de l'app, puis la
/// carte lit `pmtiles://file://` (DEC-110). La copie est refaite seulement si
/// sa taille diffère de l'asset (copie interrompue ou tuiles mises à jour).
final class TuilesRepository {
  TuilesRepository({
    required this.chargerAsset,
    required this.dossierApp,
    this.web = false,
    this.adressePage = _adressePage,
  });

  final Future<ByteData> Function(String chemin) chargerAsset;
  final Future<Directory> Function() dossierApp;

  /// Vrai dans un navigateur, où il n'y a ni fichier local ni `asset://`.
  final bool web;

  /// Adresse de la page qui sert l'app (web seulement).
  final Uri Function() adressePage;

  Future<Result<SourcesCarte>> sourcesCarte() async {
    // Sur le web, le fichier est servi avec la page : MapLibre GL JS le lit
    // par son URL, sans copie (DEC-119). Les assets Flutter sont servis sous
    // `assets/` à côté de la page, d'où le double `assets/assets/`.
    if (web) {
      final assets = adressePage().resolve('assets/');
      return Ok((
        tuiles: 'pmtiles://${assets.resolve(assetTuiles)}',
        glyphes: '${assets.resolve('assets/glyphes/')}{fontstack}/{range}.pbf',
      ));
    }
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
      return Ok((
        tuiles: 'pmtiles://file://${copie.path}',
        glyphes: glyphesAndroid,
      ));
    } catch (e, pile) {
      _log.erreur('tuiles de la carte indisponibles', e, pile);
      return Err(InconnueFailure('Tuiles de la carte indisponibles : $e'));
    }
  }
}

Uri _adressePage() => Uri.base;

@riverpod
TuilesRepository tuilesRepository(Ref ref) => TuilesRepository(
  chargerAsset: rootBundle.load,
  dossierApp: getApplicationSupportDirectory,
  web: kIsWeb,
);
