import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/parcours_embarque_repository.dart';
import 'progression.dart';

export 'progression.dart';

part 'suivi_parcours.g.dart';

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
  EtatParcours build() => const JamaisCommence();

  void demarrer(Parcours parcours) => throw UnimplementedError();

  /// Étape vue dès l'ouverture de sa fiche, sans vérification (R4). Renvoie
  /// `true` si elle ne l'était pas encore.
  bool ouvrir(int index) => throw UnimplementedError();

  /// Au retour de la fiche d'une étape vue pour la première fois, la suivante
  /// devient courante (R5) ; après la dernière, le parcours se termine (R13).
  void revenirDe(int index) => throw UnimplementedError();

  void precedente() => throw UnimplementedError();
  void suivante() => throw UnimplementedError();

  /// Passe à la suivante en laissant l'étape non vue (DEC-40) ; sur la
  /// dernière, termine le parcours.
  void sauter() => throw UnimplementedError();

  void abandonner() => throw UnimplementedError();
}
