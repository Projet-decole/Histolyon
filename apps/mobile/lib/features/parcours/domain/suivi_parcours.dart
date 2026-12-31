import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/models/failure.dart';
import '../../../core/session/session_providers.dart';
import '../data/historique_parcours_repository.dart';
import '../data/parcours_embarque_repository.dart';
import '../data/parcours_en_cours_repository.dart';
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

/// Ce que devient le parcours pendant la session.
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
    this.plageAvant,
  });

  final Parcours parcours;
  final Progression progression;

  /// La plage du slider avant le départ, rendue à la fin ou à l'arrêt.
  final PlageEpoques? plageAvant;

  EnCours _avec(Progression progression) => EnCours(
    parcours: parcours,
    progression: progression,
    plageAvant: plageAvant,
  );

  Etape get etape => parcours.etapes[progression.courante];

  /// L'étape qui suit la courante, ou `null` sur la dernière.
  Etape? get suivante =>
      progression.derniere ? null : parcours.etapes[progression.courante + 1];

  /// Index de l'étape dont le pin est [slug], ou `null` hors du parcours.
  int? indexDe(String slug) {
    final i = parcours.etapes.indexWhere((e) => e.pinSlug == slug);
    return i < 0 ? null : i;
  }
}

/// « Terminer la balade » sur la dernière étape (CAP-D3.5 R13).
final class Termine extends EtatParcours {
  const Termine({required this.parcours, required this.lues});

  final Parcours parcours;

  /// Index des étapes réellement lues (DEC-09).
  final Set<int> lues;
}

final class Abandonne extends EtatParcours {
  const Abandonne();
}

/// Fait vivre le parcours en pas à pas manuel (CAP-D3.4, CAP-D3.5, DEC-123).
/// Il tient à jour `parcoursActif` et `etapeCourante` de la session et place le
/// slider sur l'époque de l'étape, écrit l'historique local, et garde sur
/// l'appareil de quoi reprendre.
@Riverpod(keepAlive: true)
class SuiviParcours extends _$SuiviParcours {
  @override
  EtatParcours build() {
    // Les providers de session s'effacent quand personne ne les écoute : le
    // suivi, gardé en mémoire, les retient.
    ref.listen(parcoursActifProvider, (_, _) {});
    ref.listen(etapeCouranteProvider, (_, _) {});
    ref.listen(plageEpoquesSelectionProvider, (_, _) {});
    // Après la construction : la reprise écrit dans l'état.
    Future(_reprendre);
    return const JamaisCommence();
  }

  void demarrer(Parcours parcours) {
    final plageAvant = switch (state) {
      EnCours(:final plageAvant) => plageAvant,
      _ => ref.read(plageEpoquesSelectionProvider),
    };
    _installer(
      EnCours(
        parcours: parcours,
        progression: Progression(total: parcours.etapes.length),
        plageAvant: plageAvant,
      ),
    );
    ref
        .read(historiqueParcoursRepositoryProvider)
        .parcoursCommence(parcours.id);
  }

  /// Rend l'étape [index] courante, sans la marquer lue.
  void aller(int index) {
    if (state case final EnCours etat) {
      _avancer(etat, etat.progression.aller(index));
    }
  }

  /// Le récit du pin [slug] s'ouvre : si c'est une étape, elle est lue, sans
  /// vérification, d'où qu'on l'ait ouvert (R4). Un autre lieu ne compte pas.
  void lire(String slug) {
    final etat = state;
    if (etat is! EnCours) return;
    final index = etat.indexDe(slug);
    if (index == null) return;
    final nouvelle = !etat.progression.lues.contains(index);
    _avancer(etat, etat.progression.lire(index));
    if (nouvelle) {
      ref
          .read(historiqueParcoursRepositoryProvider)
          .etapeVue(etat.parcours.etapes[index].pinId);
    }
  }

  /// « Continuer la balade » : l'étape suivante ; sur la dernière, « Terminer
  /// la balade ».
  void continuer() {
    final etat = state;
    if (etat is! EnCours) return;
    if (!etat.progression.derniere) {
      return aller(etat.progression.courante + 1);
    }
    _quitter(
      etat,
      Termine(parcours: etat.parcours, lues: etat.progression.lues),
    );
    ref
        .read(historiqueParcoursRepositoryProvider)
        .parcoursTermine(etat.parcours.id);
  }

  void arreter() {
    if (state case final EnCours etat) _quitter(etat, const Abandonne());
  }

  /// Au lancement de l'app : retrouve le parcours laissé en cours, sauf si
  /// l'utilisateur en a déjà démarré un.
  Future<void> _reprendre() async {
    if (!ref.mounted) return;
    final garde = await ref.read(parcoursEnCoursRepositoryProvider).lire();
    if (!ref.mounted) return;
    if (garde case Ok(value: final g?)) {
      final tous = await ref.read(parcoursEmbarqueRepositoryProvider).tous();
      if (!ref.mounted || state is! JamaisCommence) return;
      if (tous case Ok(:final value)) {
        final parcours = value.where((p) => p.id == g.parcoursId).firstOrNull;
        if (parcours == null) return;
        final slugs = [for (final e in parcours.etapes) e.pinSlug];
        _installer(
          EnCours(
            parcours: parcours,
            progression: Progression(
              total: slugs.length,
              lues: {
                for (final (i, s) in slugs.indexed)
                  if (g.etapesLues.contains(s)) i,
              },
            ).aller(slugs.indexOf(g.etapeCourante)),
          ),
        );
      }
    }
  }

  void _installer(EnCours etat) {
    ref.read(parcoursActifProvider.notifier).definir(etat.parcours.id);
    state = etat;
    _etapeChangee(etat);
    _garder(etat);
  }

  void _avancer(EnCours avant, Progression progression) {
    final etat = avant._avec(progression);
    state = etat;
    // Le slider ne se replace qu'au changement d'étape : d'ici là, le geste de
    // l'utilisateur prime (DEC-07).
    if (progression.courante != avant.progression.courante) {
      _etapeChangee(etat);
    }
    _garder(etat);
  }

  void _etapeChangee(EnCours etat) {
    ref.read(etapeCouranteProvider.notifier).definir(etat.progression.courante);
    final epoque = etat.etape.epoqueSlug;
    ref.read(plageEpoquesSelectionProvider.notifier).definir((
      depuis: epoque,
      jusqua: epoque,
    ));
  }

  void _quitter(EnCours etat, EtatParcours apres) {
    ref.read(parcoursActifProvider.notifier).definir(null);
    ref.read(plageEpoquesSelectionProvider.notifier).definir(etat.plageAvant);
    state = apres;
    ref.read(parcoursEnCoursRepositoryProvider).oublier();
  }

  void _garder(EnCours etat) {
    final etapes = etat.parcours.etapes;
    ref.read(parcoursEnCoursRepositoryProvider).garder((
      parcoursId: etat.parcours.id,
      etapeCourante: etat.etape.pinSlug,
      etapesLues: [for (final i in etat.progression.lues) etapes[i].pinSlug],
    ));
  }
}
