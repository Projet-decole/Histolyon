import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/models/failure.dart';
import '../data/frise_repository.dart';

export '../../../core/session/session_providers.dart' show PlageEpoques;
export '../data/frise_repository.dart'
    show EpoqueFrise, PeriodeFrise, FriseEpoques, IndicesPlage, FenetreFrise;

part 'frise_epoques.g.dart';

/// La frise du slider (CAP-D1.2). Un échec de lecture est levé en `Failure`
/// (état d'erreur de l'écran) ; pas de nouvel essai automatique : relire le
/// même contenu embarqué donnerait le même échec.
@Riverpod(retry: _sansNouvelEssai)
Future<FriseEpoques> frise(Ref ref) async {
  final resultat = await ref.watch(friseRepositoryProvider).frise();
  return switch (resultat) {
    Ok(:final value) => value,
    Err(:final failure) => throw failure,
  };
}

Duration? _sansNouvelEssai(int essai, Object erreur) => null;
