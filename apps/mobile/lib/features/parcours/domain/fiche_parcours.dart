import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/models/failure.dart';
import '../data/parcours_embarque_repository.dart';

export '../data/parcours_embarque_repository.dart'
    show Parcours, Etape, Densite;

part 'fiche_parcours.g.dart';

/// Le parcours du MVP (CAP-D3.3). Un échec est levé en `Failure` (état
/// d'erreur de l'écran, « Réessayer »).
///
/// Pas de nouvel essai automatique : relire le même contenu embarqué donnerait
/// le même échec.
@Riverpod(retry: _sansNouvelEssai)
Future<Parcours> ficheParcours(Ref ref) async =>
    switch (await ref.watch(parcoursEmbarqueRepositoryProvider).parcours()) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };

Duration? _sansNouvelEssai(int essai, Object erreur) => null;
