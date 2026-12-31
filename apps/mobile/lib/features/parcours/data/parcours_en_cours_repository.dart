import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/app_database_provider.dart';
import '../../../core/log/app_logger.dart';
import '../../../core/models/failure.dart';
import '../../../core/profile/profile_repository.dart';

part 'parcours_en_cours_repository.g.dart';

const _log = AppLogger('parcours');
const _cle = 'parcours_en_cours';

/// Où l'utilisateur en était. Les étapes sont désignées par le slug de leur
/// pin : une étape ajoutée au contenu entre-temps ne décale rien.
typedef ParcoursGarde = ({
  String parcoursId,
  String etapeCourante,
  List<String> etapesLues,
});

/// Garde le parcours en cours sur l'appareil, pour le reprendre quand l'app
/// est rouverte (DEC-123). Une préférence du Profil local : elle ne quitte
/// jamais l'appareil.
class ParcoursEnCoursRepository {
  ParcoursEnCoursRepository(this._db);

  final AppDatabase _db;

  /// Une écriture à la fois : deux gestes rapprochés gardent leur ordre.
  Future<void> _file = Future.value();

  Future<Result<void>> garder(ParcoursGarde p) => _enFile((profilId) async {
    await _db
        .into(_db.preference)
        .insertOnConflictUpdate(
          PreferenceCompanion.insert(
            profilId: profilId,
            cle: _cle,
            valeur: jsonEncode({
              'parcours': p.parcoursId,
              'etape': p.etapeCourante,
              'lues': p.etapesLues,
            }),
          ),
        );
  });

  Future<Result<void>> oublier() => _enFile((profilId) async {
    await (_db.delete(
      _db.preference,
    )..where((l) => l.profilId.equals(profilId) & l.cle.equals(_cle))).go();
  });

  /// Le parcours gardé, ou `null`. Une valeur illisible vaut « aucun ».
  Future<Result<ParcoursGarde?>> lire() async {
    await _file;
    try {
      final ligne = await (_db.select(
        _db.preference,
      )..where((l) => l.cle.equals(_cle))).getSingleOrNull();
      if (ligne == null) return const Ok(null);
      return switch (jsonDecode(ligne.valeur)) {
        {
          'parcours': final String parcours,
          'etape': final String etape,
          'lues': final List<Object?> lues,
        } =>
          Ok((
            parcoursId: parcours,
            etapeCourante: etape,
            etapesLues: lues.whereType<String>().toList(),
          )),
        _ => const Ok(null),
      };
    } catch (e, pile) {
      _log.erreur('lecture du parcours en cours', e, pile);
      return const Err(InconnueFailure('Parcours en cours indisponible'));
    }
  }

  Future<Result<void>> _enFile(Future<void> Function(String) action) {
    final ecriture = _file.then((_) => _essayer(action));
    _file = ecriture;
    return ecriture;
  }

  Future<Result<void>> _essayer(Future<void> Function(String) action) async {
    try {
      switch (await ProfileRepository(_db).assurerProfilLocal()) {
        case Err(:final failure):
          return Err(failure);
        case Ok(value: final p):
          await action(p.id);
          return const Ok(null);
      }
    } catch (e, pile) {
      _log.erreur('écriture du parcours en cours', e, pile);
      return const Err(InconnueFailure('Parcours en cours indisponible'));
    }
  }
}

/// Gardé en mémoire : c'est lui qui tient la file des écritures.
@Riverpod(keepAlive: true)
ParcoursEnCoursRepository parcoursEnCoursRepository(Ref ref) =>
    ParcoursEnCoursRepository(ref.watch(appDatabaseProvider));
