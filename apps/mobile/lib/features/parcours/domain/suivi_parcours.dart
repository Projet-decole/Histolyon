import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/models/failure.dart';
import '../../../core/session/session_providers.dart';
import '../data/historique_parcours_repository.dart';
import '../data/parcours_embarque_repository.dart';
import 'progression.dart';

export '../data/parcours_embarque_repository.dart' show Parcours, Etape;
export '../data/historique_parcours_repository.dart' show FinPrecedente;
export 'progression.dart';

part 'suivi_parcours.g.dart';

/// La dernière fin du parcours, rappelée sur sa fiche (CAP-D3.3). Relue de
/// l'historique local, donc connue aussi après une fermeture de l'app. Une
/// lecture en échec ne montre aucun rappel.
@riverpod
Future<FinPrecedente?> derniereFin(Ref ref, String parcoursId) async {
  // Une fin qui vient d'arriver change la réponse.
  ref.watch(suiviParcoursProvider);
  final fin = await ref
      .watch(historiqueParcoursRepositoryProvider)
      .derniereFin(parcoursId);
  return switch (fin) {
    Ok(:final value) => value,
    Err() => null,
  };
}

/// Ce que devient le parcours du MVP pendant la session.
sealed class EtatParcours {
  const EtatParcours();
}

final class JamaisCommence extends EtatParcours {
  const JamaisCommence();
}

final class EnCours extends EtatParcours {
  const EnCours({
    required this.parcours,
    required this.progression,
    required this.debut,
  });

  final Parcours parcours;
  final Progression progression;
  final DateTime debut;

  EnCours _avec(Progression progression) =>
      EnCours(parcours: parcours, progression: progression, debut: debut);

  Etape get etape => parcours.etapes[progression.courante];
}

/// Dernière étape vue ou sautée (CAP-D3.5 R13).
final class Termine extends EtatParcours {
  const Termine({
    required this.parcours,
    required this.vues,
    required this.duree,
  });

  final Parcours parcours;

  /// Index des étapes réellement vues (DEC-09).
  final Set<int> vues;
  final Duration duree;
}

final class Abandonne extends EtatParcours {
  const Abandonne();
}

/// Fait vivre le parcours en pas à pas manuel (CAP-D3.4, CAP-D3.5). Il tient
/// à jour `parcoursActif` et `etapeCourante` de la session, que les autres
/// features lisent, et écrit l'historique local.
///
/// Gardé en mémoire tant que l'app est ouverte ; la reprise après une
/// fermeture de l'app n'est pas décidée (QO-301).
@Riverpod(keepAlive: true)
class SuiviParcours extends _$SuiviParcours {
  @override
  EtatParcours build() {
    // Les providers de session s'effacent quand personne ne les écoute : le
    // suivi, gardé en mémoire, les retient.
    ref.listen(parcoursActifProvider, (_, _) {});
    ref.listen(etapeCouranteProvider, (_, _) {});
    return const JamaisCommence();
  }

  void demarrer(Parcours parcours) {
    ref.read(parcoursActifProvider.notifier).definir(parcours.id);
    _avancer(
      EnCours(
        parcours: parcours,
        progression: Progression(total: parcours.etapes.length),
        debut: DateTime.now(),
      ),
    );
    ref
        .read(historiqueParcoursRepositoryProvider)
        .parcoursCommence(parcours.id);
  }

  /// Étape vue dès l'ouverture de sa fiche, sans vérification (R4). Renvoie
  /// `true` si le parcours doit avancer au retour : l'étape n'était pas encore
  /// vue, ou c'est la dernière, qui mène toujours à la fin.
  bool ouvrir(int index) {
    final etat = state;
    if (etat is! EnCours) return false;
    if (etat.progression.vues.contains(index)) {
      return index == etat.progression.total - 1;
    }
    _avancer(etat._avec(etat.progression.voir(index)));
    ref
        .read(historiqueParcoursRepositoryProvider)
        .etapeVue(etat.parcours.etapes[index].pinId);
    return true;
  }

  /// Au retour de la fiche d'une étape vue pour la première fois, la suivante
  /// devient courante (R5) ; après la dernière, le parcours se termine (R13).
  void revenirDe(int index) => _passer(index);

  void precedente() {
    if (state case final EnCours etat) {
      _avancer(
        etat._avec(etat.progression.aller(etat.progression.courante - 1)),
      );
    }
  }

  void suivante() {
    if (state case final EnCours etat) {
      _avancer(
        etat._avec(etat.progression.aller(etat.progression.courante + 1)),
      );
    }
  }

  /// Passe à la suivante en laissant l'étape non vue (DEC-40) ; sur la
  /// dernière, termine le parcours.
  void sauter() {
    if (state case final EnCours etat) _passer(etat.progression.courante);
  }

  void abandonner() {
    if (state is! EnCours) return;
    ref.read(parcoursActifProvider.notifier).definir(null);
    state = const Abandonne();
  }

  /// Après l'étape [index] : la suivante, ou la fin.
  void _passer(int index) {
    final etat = state;
    if (etat is! EnCours) return;
    if (index < etat.progression.total - 1) {
      return _avancer(etat._avec(etat.progression.aller(index + 1)));
    }
    ref.read(parcoursActifProvider.notifier).definir(null);
    state = Termine(
      parcours: etat.parcours,
      vues: etat.progression.vues,
      duree: DateTime.now().difference(etat.debut),
    );
    ref
        .read(historiqueParcoursRepositoryProvider)
        .parcoursTermine(etat.parcours.id);
  }

  void _avancer(EnCours etat) {
    state = etat;
    ref.read(etapeCouranteProvider.notifier).definir(etat.progression.courante);
  }
}
