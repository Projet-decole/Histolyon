import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/contenu/chargeur_contenu.dart';
import '../../../core/contenu/chargeur_contenu_provider.dart';
import '../../../core/log/app_logger.dart';
import '../../../core/models/failure.dart';

part 'pins_carte_repository.g.dart';

const _log = AppLogger('carte');

/// Un pin tel que la carte le dessine (CAP-D2.1) et l'aperçoit (CAP-D2.4) :
/// de quoi le placer, le filtrer, le nommer et le présenter en quelques
/// secondes, sans son récit complet.
final class PinCarte {
  const PinCarte({
    required this.slug,
    required this.titre,
    required this.categorie,
    required this.categorieSlug,
    required this.epoques,
    required this.lat,
    required this.lon,
    this.epoqueLibelles = const [],
    this.teaser = '',
  });

  final String slug;
  final String titre;

  /// Libellé de la catégorie (ex. « Architecture »).
  final String categorie;

  /// Slug de la catégorie, qui choisit son icône (R3).
  final String categorieSlug;

  /// Slugs des époques (une seule au MVP, DEC-02).
  final List<String> epoques;
  final double lat;
  final double lon;

  /// Libellés des époques, pour l'aperçu (ex. « XIXe siècle »).
  final List<String> epoqueLibelles;

  /// Court extrait du récit, pour l'aperçu (CAP-D2.4 R3).
  final String teaser;
}

/// Lit les pins à placer sur la carte dans le contenu embarqué (DEC-04).
/// Sont écartés : un pin sans catégorie ou sans époque connue (R1) et un pin
/// sans coordonnées (R2, INV-09).
class PinsCarteRepository {
  PinsCarteRepository(this._chargeur);

  final ChargeurContenu _chargeur;

  Future<Result<List<PinCarte>>> pins() async {
    try {
      final contenu = await _chargeur.charger();
      final categories = {
        for (final c in contenu.categories) c.slug: c.libelle,
      };
      final libellesEpoques = {
        for (final e in contenu.epoques) e.slug: e.libelle,
      };
      final epoques = libellesEpoques.keys.toSet();
      return Ok([
        for (final p in contenu.pins)
          if (_place(p, categories, epoques))
            PinCarte(
              slug: p.slug,
              titre: p.titre,
              categorie: categories[p.categorie]!,
              categorieSlug: p.categorie,
              epoques: [
                for (final e in p.epoques)
                  if (epoques.contains(e)) e,
              ],
              lat: p.localisation!.lat,
              lon: p.localisation!.lon,
              epoqueLibelles: [for (final e in p.epoques) ?libellesEpoques[e]],
              teaser: p.teaser,
            ),
      ]);
    } catch (e, pile) {
      _log.erreur('lecture des pins de la carte', e, pile);
      return Err(InconnueFailure('$e'));
    }
  }

  bool _place(
    PinContenu p,
    Map<String, String> categories,
    Set<String> epoques,
  ) =>
      p.localisation != null &&
      categories.containsKey(p.categorie) &&
      p.epoques.any(epoques.contains);
}

@riverpod
PinsCarteRepository pinsCarteRepository(Ref ref) =>
    PinsCarteRepository(ref.watch(chargeurContenuProvider));
