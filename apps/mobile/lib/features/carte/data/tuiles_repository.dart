import 'dart:io';
import 'dart:typed_data';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/models/failure.dart';

part 'tuiles_repository.g.dart';

// Squelette (#98) : les tests d'abord.
const assetTuiles = 'assets/carte/lyon.pmtiles';

final class TuilesRepository {
  TuilesRepository({required this.chargerAsset, required this.dossierApp});

  final Future<ByteData> Function(String chemin) chargerAsset;
  final Future<Directory> Function() dossierApp;

  Future<Result<String>> cheminTuiles() async =>
      const Err(InconnueFailure('à faire'));
}

@riverpod
TuilesRepository tuilesRepository(Ref ref) => throw UnimplementedError();
