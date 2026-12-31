import '../../../core/trace/projection.dart';

/// Une étape telle que la carte la dessine.
final class EtapeSurCarte {
  const EtapeSurCarte({
    required this.slug,
    required this.titre,
    required this.lieu,
    this.trace = const [],
    this.lue = false,
  });

  /// Slug du pin de l'étape.
  final String slug;
  final String titre;
  final PointTrace lieu;

  /// Le chemin depuis l'étape précédente ; vide pour la première, ou quand le
  /// contenu ne le donne pas.
  final List<PointTrace> trace;
  final bool lue;
}

/// Le parcours en cours tel que la carte le dessine (CAP-D3.4 R5). La carte ne
/// connaît pas la feature `parcours` : c'est `app/` qui le lui traduit.
final class ParcoursSurCarte {
  const ParcoursSurCarte({
    required this.id,
    required this.etapes,
    required this.courante,
  });

  final String id;
  final List<EtapeSurCarte> etapes;

  /// Index de l'étape courante.
  final int courante;

  /// Les chemins entre étapes, dans l'ordre : un de moins que d'étapes.
  List<List<PointTrace>> get segments => const [];

  /// Tous les points du parcours.
  List<PointTrace> get tout => const [];

  /// Le chemin qui mène à l'étape courante ; pour la première, celui qui en
  /// part.
  List<PointTrace> get abords => const [];
}
