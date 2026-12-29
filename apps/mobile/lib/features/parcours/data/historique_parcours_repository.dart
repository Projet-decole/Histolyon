import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:uuid/uuid.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/app_database_provider.dart';
import '../../../core/log/app_logger.dart';
import '../../../core/models/failure.dart';
import '../../../core/profile/profile_repository.dart';

part 'historique_parcours_repository.g.dart';

const _log = AppLogger('parcours');

/// La dernière fois que le parcours a été mené à son terme.
final class FinPrecedente {
  const FinPrecedente({required this.date, required this.etapesVues});

  /// En heure locale.
  final DateTime date;
  final int etapesVues;
}

/// Écrit la vie d'un parcours dans l'historique local
/// (ENT-HISTORIQUE-DE-VISITE) : il ne quitte jamais l'appareil (INV-06) et ne
/// fait que s'allonger. Une étape sautée n'y laisse aucune trace (DEC-09).
class HistoriqueParcoursRepository {
  HistoriqueParcoursRepository(
    this._db, {
    Uuid? uuid,
    DateTime Function()? heure,
  }) : _uuid = uuid ?? const Uuid(),
       _heure = heure ?? DateTime.now;

  final AppDatabase _db;
  final Uuid _uuid;
  final DateTime Function() _heure;

  Future<Result<void>> parcoursCommence(String parcoursId) =>
      _ecrire('parcours_engage', 'parcours', parcoursId);

  /// La cible est le pin de l'étape (DEC-72).
  Future<Result<void>> etapeVue(String pinId) =>
      _ecrire('etape_visitee', 'pin', pinId);

  Future<Result<void>> parcoursTermine(String parcoursId) =>
      _ecrire('parcours_termine', 'parcours', parcoursId);

  /// Relit la dernière fin du parcours, ou `null` s'il n'a jamais été terminé.
  ///
  /// Les lignes se lisent dans l'ordre d'écriture : l'historique ne fait que
  /// s'allonger, et l'horloge du téléphone peut reculer.
  Future<Result<FinPrecedente?>> derniereFin(String parcoursId) async {
    await _file;
    try {
      final lignes = await (_db.select(
        _db.historiqueVisite,
      )..orderBy([(l) => OrderingTerm(expression: l.rowId)])).get();
      final fin = lignes.lastIndexWhere(
        (l) => l.typeEvenement == 'parcours_termine' && l.cibleId == parcoursId,
      );
      if (fin < 0) return const Ok(null);
      final passage = lignes
          .take(fin)
          .toList()
          .reversed
          .takeWhile((l) => l.typeEvenement != 'parcours_engage');
      return Ok(
        FinPrecedente(
          date: lignes[fin].horodatage.toLocal(),
          etapesVues: {
            for (final l in passage)
              if (l.typeEvenement == 'etape_visitee') l.cibleId,
          }.length,
        ),
      );
    } catch (e, pile) {
      _log.erreur('lecture de l’historique', e, pile);
      return const Err(InconnueFailure('Historique indisponible'));
    }
  }

  /// Une écriture à la fois : deux gestes rapprochés gardent leur ordre.
  Future<void> _file = Future.value();

  Future<Result<void>> _ecrire(
    String evenement,
    String typeDeCible,
    String cibleId,
  ) {
    final horodatage = _heure().toUtc();
    final ecriture = _file.then(
      (_) => _inserer(evenement, typeDeCible, cibleId, horodatage),
    );
    _file = ecriture;
    return ecriture;
  }

  Future<Result<void>> _inserer(
    String evenement,
    String typeDeCible,
    String cibleId,
    DateTime horodatage,
  ) async {
    try {
      final profil = await ProfileRepository(_db).assurerProfilLocal();
      switch (profil) {
        case Err(:final failure):
          return Err(failure);
        case Ok(value: final p):
          await _db
              .into(_db.historiqueVisite)
              .insert(
                HistoriqueVisiteCompanion.insert(
                  id: _uuid.v4(),
                  profilId: p.id,
                  typeEvenement: evenement,
                  typeDeCible: typeDeCible,
                  cibleId: cibleId,
                  horodatage: horodatage,
                ),
              );
          return const Ok(null);
      }
    } catch (e, pile) {
      _log.erreur('écriture de l’historique', e, pile);
      return const Err(InconnueFailure('Historique indisponible'));
    }
  }
}

/// Gardé en mémoire : c'est lui qui tient la file des écritures.
@Riverpod(keepAlive: true)
HistoriqueParcoursRepository historiqueParcoursRepository(Ref ref) =>
    HistoriqueParcoursRepository(ref.watch(appDatabaseProvider));
