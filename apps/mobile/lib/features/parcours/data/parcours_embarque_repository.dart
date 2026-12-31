import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/contenu/chargeur_contenu.dart';
import '../../../core/contenu/chargeur_contenu_provider.dart';
import '../../../core/log/app_logger.dart';
import '../../../core/models/failure.dart';
import '../../../core/trace/projection.dart';

part 'parcours_embarque_repository.g.dart';

const _log = AppLogger('parcours');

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
    required this.epoqueSlug,
    required this.lieu,
    this.trace = const [],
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
  final String epoqueSlug;
  final PointTrace lieu;

  /// Le chemin depuis l'étape précédente ; vide pour la première.
  final List<PointTrace> trace;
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

/// Lit les parcours dans le contenu embarqué (DEC-04, DEC-13).
class ParcoursEmbarqueRepository {
  ParcoursEmbarqueRepository(this._chargeur);

  final ChargeurContenu _chargeur;

  /// Un parcours qui cite un pin, une catégorie ou une époque inconnus, ou un
  /// pin sans lieu, est refusé en entier : `validate_content.dart` l'interdit
  /// déjà, et une étape manquante fausserait « Étape n sur Y ».
  Future<Result<List<Parcours>>> tous() async {
    try {
      final contenu = await _chargeur.charger();
      final pins = {for (final x in contenu.pins) x.slug: x};
      final categories = {
        for (final c in contenu.categories) c.slug: c.libelle,
      };
      final epoques = {for (final e in contenu.epoques) e.slug: e.libelle};
      return Ok([
        for (final p in contenu.parcours)
          Parcours(
            id: p.id,
            slug: p.slug,
            titre: p.titre,
            teaser: p.teaser,
            densite: Densite.values.byName(p.densite),
            epoques: [
              for (final e in contenu.epoques)
                if (p.epoques.contains(e.slug)) e.libelle,
            ],
            conclusion: p.conclusion,
            signature: p.signature,
            dureeMinutes: p.dureeMinutes,
            distanceMetres: p.distanceMetres,
            etapes: [
              for (final e in p.etapes)
                _etape(e, pins[e.pin]!, categories, epoques),
            ],
          ),
      ]);
    } catch (e, pile) {
      _log.erreur('lecture des parcours', e, pile);
      return Err(InconnueFailure('$e'));
    }
  }

  Etape _etape(
    EtapeContenu e,
    PinContenu pin,
    Map<String, String> categories,
    Map<String, String> epoques,
  ) => Etape(
    position: e.position,
    pinId: pin.id,
    pinSlug: pin.slug,
    titre: pin.titre,
    categorie: categories[pin.categorie]!,
    categorieSlug: pin.categorie,
    epoque: epoques[pin.epoques.first]!,
    epoqueSlug: pin.epoques.first,
    lieu: (lat: pin.localisation!.lat, lon: pin.localisation!.lon),
    trace: [for (final t in e.trace) (lat: t.lat, lon: t.lon)],
    teaser: pin.teaser,
    introduction: e.introduction,
  );
}

@riverpod
ParcoursEmbarqueRepository parcoursEmbarqueRepository(Ref ref) =>
    ParcoursEmbarqueRepository(ref.watch(chargeurContenuProvider));
