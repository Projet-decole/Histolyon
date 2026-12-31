import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/models/failure.dart';
import '../data/parcours_embarque_repository.dart';

export '../data/parcours_embarque_repository.dart'
    show Parcours, Etape, Densite;

part 'catalogue_parcours.g.dart';

/// Les parcours publiés (CAP-D3.2). Un échec est levé en `Failure` (état
/// d'erreur de l'écran, « Réessayer »).
///
/// Pas de nouvel essai automatique : relire le même contenu embarqué donnerait
/// le même échec.
@Riverpod(retry: _sansNouvelEssai)
Future<List<Parcours>> catalogueParcours(Ref ref) async =>
    switch (await ref.watch(parcoursEmbarqueRepositoryProvider).tous()) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };

Duration? _sansNouvelEssai(int essai, Object erreur) => null;
