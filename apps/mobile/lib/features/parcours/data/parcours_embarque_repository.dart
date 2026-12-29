import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/contenu/chargeur_contenu.dart';
import '../../../core/contenu/chargeur_contenu_provider.dart';
import '../../../core/models/failure.dart';

part 'parcours_embarque_repository.g.dart';

/// Une étape telle que la feature la lit : le pin y est déjà résolu.
final class Etape {
  const Etape({
    required this.position,
    required this.pinId,
    required this.pinSlug,
    required this.titre,
    required this.categorie,
    required this.categorieSlug,
    required this.epoque,
    required this.teaser,
    this.introduction,
  });

  /// À partir de 1.
  final int position;
  final String pinId;
  final String pinSlug;

  /// Titre du pin : une étape n'en a pas d'autre (ENT-ETAPE).
  final String titre;
  final String categorie;
  final String categorieSlug;

  /// Libellé de l'époque du pin (une seule au MVP, DEC-02).
  final String epoque;
  final String teaser;
  final String? introduction;
}

/// Densité du contenu, en trois niveaux (CAP-D3.3 R4).
enum Densite { legere, intermediaire, dense }

/// Un parcours éditorial : ses étapes et ses époques sont résolues.
final class Parcours {
  const Parcours({
    required this.id,
    required this.slug,
    required this.titre,
    required this.teaser,
    required this.densite,
    required this.epoques,
    required this.etapes,
    this.conclusion,
    this.signature,
    this.dureeMinutes,
    this.distanceMetres,
  });

  final String id;
  final String slug;
  final String titre;
  final String teaser;
  final Densite densite;

  /// Libellés des époques traversées, dans l'ordre du slider.
  final List<String> epoques;
  final List<Etape> etapes;
  final String? conclusion;
  final String? signature;
  final int? dureeMinutes;
  final int? distanceMetres;
}

/// Lit l'unique parcours du MVP dans le contenu embarqué (DEC-04, DEC-13).
class ParcoursEmbarqueRepository {
  ParcoursEmbarqueRepository(this._chargeur);

  // ignore: unused_field
  final ChargeurContenu _chargeur;

  Future<Result<Parcours>> parcours() => throw UnimplementedError();
}

@riverpod
ParcoursEmbarqueRepository parcoursEmbarqueRepository(Ref ref) =>
    ParcoursEmbarqueRepository(ref.watch(chargeurContenuProvider));
