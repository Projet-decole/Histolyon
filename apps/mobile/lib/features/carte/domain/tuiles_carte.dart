import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/models/failure.dart';
import '../data/tuiles_repository.dart';

part 'tuiles_carte.g.dart';

/// Chemin local du fichier de tuiles de Lyon (CAP-D1.1, R6). Un échec est
/// levé en `Failure` (état d'erreur du fond de carte) ; pas de nouvel essai
/// automatique : relire le même fichier embarqué donnerait le même échec.
@Riverpod(keepAlive: true, retry: _sansNouvelEssai)
Future<String> cheminTuiles(Ref ref) async {
  final resultat = await ref.watch(tuilesRepositoryProvider).cheminTuiles();
  return switch (resultat) {
    Ok(:final value) => value,
    Err(:final failure) => throw failure,
  };
}

Duration? _sansNouvelEssai(int essai, Object erreur) => null;
