import 'dart:convert';

import 'package:flutter/services.dart';

import '../log/app_logger.dart';

const _log = AppLogger('contenu');

/// Chemin de l'instantané embarqué, généré par
/// `dart run tools/gen_contenu_embarque.dart` (DEC-04). Ne pas l'éditer.
const cheminContenuEmbarque = 'assets/contenu/contenu.json';

/// Le contenu embarqué est absent ou illisible. Le repository (`data/`) la
/// convertit en `Failure` ; elle ne sort jamais de `data/`.
class ContenuIndisponible implements Exception {
  const ContenuIndisponible(this.message);
  final String message;

  @override
  String toString() => 'ContenuIndisponible: $message';
}

final class EpoqueContenu {
  const EpoqueContenu({
    required this.id,
    required this.slug,
    required this.libelle,
    required this.borneDebut,
    required this.borneFin,
    required this.ordre,
  });

  factory EpoqueContenu.depuisJson(Map<String, dynamic> j) => EpoqueContenu(
    id: j['id'] as String,
    slug: j['slug'] as String,
    libelle: j['libelle'] as String,
    borneDebut: j['borne_debut'] as int,
    borneFin: j['borne_fin'] as int,
    ordre: j['ordre'] as int,
  );

  final String id;
  final String slug;
  final String libelle;
  final int borneDebut;
  final int borneFin;
  final int ordre;
}

/// Une période : regroupe des époques contiguës (DEC-112).
final class PeriodeContenu {
  const PeriodeContenu({
    required this.id,
    required this.slug,
    required this.libelle,
    required this.ordre,
    required this.epoques,
  });

  factory PeriodeContenu.depuisJson(Map<String, dynamic> j) => PeriodeContenu(
    id: j['id'] as String,
    slug: j['slug'] as String,
    libelle: j['libelle'] as String,
    ordre: j['ordre'] as int,
    epoques: List<String>.from(j['epoques'] as List),
  );

  final String id;
  final String slug;
  final String libelle;
  final int ordre;

  /// Slugs de ses époques, dans l'ordre du slider.
  final List<String> epoques;
}

final class CategorieContenu {
  const CategorieContenu({
    required this.id,
    required this.slug,
    required this.libelle,
    required this.ordre,
  });

  factory CategorieContenu.depuisJson(Map<String, dynamic> j) =>
      CategorieContenu(
        id: j['id'] as String,
        slug: j['slug'] as String,
        libelle: j['libelle'] as String,
        ordre: j['ordre'] as int,
      );

  final String id;
  final String slug;
  final String libelle;
  final int ordre;
}

final class SourceContenu {
  const SourceContenu({
    required this.id,
    required this.slug,
    required this.type,
    required this.reference,
    required this.credit,
    this.lien,
    this.description,
  });

  factory SourceContenu.depuisJson(Map<String, dynamic> j) => SourceContenu(
    id: j['id'] as String,
    slug: j['slug'] as String,
    type: j['type'] as String,
    reference: j['reference'] as String,
    credit: j['credit'] as String,
    lien: j['lien'] as String?,
    description: j['description'] as String?,
  );

  final String id;
  final String slug;
  final String type;
  final String reference;
  final String credit;
  final String? lien;
  final String? description;
}

final class PointContenu {
  const PointContenu({required this.lat, required this.lon});

  final double lat;
  final double lon;
}

/// Encart texte après le récit (« Le saviez-vous »…).
final class EncartContenu {
  const EncartContenu({required this.type, required this.texte});

  final String type;
  final String texte;
}

final class Modele3dContenu {
  const Modele3dContenu({
    required this.slug,
    required this.titre,
    required this.chemin,
    required this.sources,
    this.attribution,
    this.echelle,
    this.lienSource,
  });

  factory Modele3dContenu.depuisJson(Map<String, dynamic> j) => Modele3dContenu(
    slug: j['slug'] as String,
    titre: j['titre'] as String,
    chemin: j['chemin'] as String,
    sources: List<String>.from(j['sources'] as List? ?? const []),
    attribution: j['attribution'] as String?,
    echelle: j['echelle']?.toString(),
  );

  static Modele3dContenu? depuisJsonOuNull(Object? j) {
    if (j == null) return null;
    try {
      return Modele3dContenu.depuisJson(j as Map<String, dynamic>);
    } catch (e, pile) {
      _log.erreur('modèle 3D illisible, ignoré', e, pile);
      return null;
    }
  }

  final String slug, titre, chemin;
  final List<String> sources;
  final String? attribution, echelle;

  /// Lien de la première source connue du modèle (page de l'auteur), résolu
  /// par le repository ; absent du fichier de contenu.
  final String? lienSource;
}

final class PinContenu {
  const PinContenu({
    required this.id,
    required this.slug,
    required this.titre,
    required this.categorie,
    required this.epoques,
    required this.sources,
    required this.localisation,
    required this.teaser,
    required this.narration,
    required this.postNarratif,
    this.modele3d,
  });

  factory PinContenu.depuisJson(Map<String, dynamic> j) {
    final narratif = j['contenu_narratif'] as Map<String, dynamic>;
    final lieu = j['localisation'] as Map<String, dynamic>?;
    return PinContenu(
      id: j['id'] as String,
      slug: j['slug'] as String,
      titre: j['titre'] as String,
      categorie: j['categorie'] as String,
      epoques: List<String>.from(j['epoques'] as List),
      sources: List<String>.from(j['sources'] as List),
      localisation: lieu == null
          ? null
          : PointContenu(
              lat: (lieu['lat'] as num).toDouble(),
              lon: (lieu['lon'] as num).toDouble(),
            ),
      teaser: narratif['teaser'] as String,
      narration: narratif['narration'] as String,
      postNarratif: [
        for (final e in (narratif['post_narratif'] as List? ?? const []))
          EncartContenu(
            type: (e as Map<String, dynamic>)['type'] as String,
            texte: e['texte'] as String,
          ),
      ],
      modele3d: Modele3dContenu.depuisJsonOuNull(j['modele_3d']),
    );
  }

  final String id;
  final String slug;
  final String titre;

  /// Slug de la catégorie.
  final String categorie;

  /// Slugs des époques (une seule au MVP, DEC-02).
  final List<String> epoques;

  /// Slugs des sources.
  final List<String> sources;

  /// Absente : le pin existe mais ne s'affiche pas sur la carte (INV-09).
  final PointContenu? localisation;
  final String teaser;
  final String narration;
  final List<EncartContenu> postNarratif;
  final Modele3dContenu? modele3d;
}

/// Une étape d'un parcours : un pin, et le liant propre au parcours.
final class EtapeContenu {
  const EtapeContenu({
    required this.position,
    required this.pin,
    this.introduction,
    this.transitionDepuisPrecedente,
    this.trace = const [],
  });

  factory EtapeContenu.depuisJson(Map<String, dynamic> j) => EtapeContenu(
    position: j['position'] as int,
    pin: j['pin'] as String,
    introduction: j['introduction'] as String?,
    transitionDepuisPrecedente: j['transition_depuis_precedente'] as String?,
    trace: [
      for (final p in j['trace_depuis_precedente'] as List? ?? const [])
        PointContenu(
          lon: ((p as List)[0] as num).toDouble(),
          lat: (p[1] as num).toDouble(),
        ),
    ],
  );

  /// À partir de 1, sans trou.
  final int position;

  /// Slug du pin.
  final String pin;
  final String? introduction;
  final String? transitionDepuisPrecedente;

  /// Le chemin à pied depuis l'étape précédente, en suivant les rues
  /// (DEC-123) ; vide pour la première étape.
  final List<PointContenu> trace;
}

final class ParcoursContenu {
  const ParcoursContenu({
    required this.id,
    required this.slug,
    required this.titre,
    required this.epoques,
    required this.densite,
    required this.teaser,
    required this.conclusion,
    required this.etapes,
    this.signature,
    this.dureeMinutes,
    this.distanceMetres,
  });

  factory ParcoursContenu.depuisJson(Map<String, dynamic> j) => ParcoursContenu(
    id: j['id'] as String,
    slug: j['slug'] as String,
    titre: j['titre'] as String,
    epoques: List<String>.from(j['epoques'] as List),
    densite: j['densite'] as String,
    teaser: j['teaser_narratif'] as String,
    conclusion: j['conclusion_narrative'] as String?,
    signature: j['signature_editoriale'] as String?,
    dureeMinutes: j['duree_estimee_minutes'] as int?,
    distanceMetres: j['distance_estimee_metres'] as int?,
    etapes: [
      for (final e in j['etapes'] as List)
        EtapeContenu.depuisJson(e as Map<String, dynamic>),
    ],
  );

  final String id;
  final String slug;
  final String titre;

  /// Slugs des époques traversées.
  final List<String> epoques;

  /// `legere`, `intermediaire` ou `dense`.
  final String densite;
  final String teaser;
  final String? conclusion;
  final String? signature;
  final int? dureeMinutes;
  final int? distanceMetres;

  /// Dans l'ordre du parcours.
  final List<EtapeContenu> etapes;
}

/// L'instantané complet : ce que l'app sait de Lyon au MVP.
final class ContenuEmbarque {
  const ContenuEmbarque({
    required this.epoques,
    this.periodes = const [],
    required this.categories,
    required this.sources,
    required this.pins,
    this.parcours = const [],
  });

  factory ContenuEmbarque.depuisJson(String texte) {
    final j = jsonDecode(texte) as Map<String, dynamic>;
    List<T> liste<T>(String cle, T Function(Map<String, dynamic>) lire) => [
      for (final e in j[cle] as List) lire(e as Map<String, dynamic>),
    ];
    return ContenuEmbarque(
      epoques: liste('epoques', EpoqueContenu.depuisJson),
      periodes: j.containsKey('periodes')
          ? liste('periodes', PeriodeContenu.depuisJson)
          : const [],
      categories: liste('categories', CategorieContenu.depuisJson),
      sources: liste('sources', SourceContenu.depuisJson),
      pins: liste('pins', PinContenu.depuisJson),
      parcours: j.containsKey('parcours')
          ? liste('parcours', ParcoursContenu.depuisJson)
          : const [],
    );
  }

  final List<EpoqueContenu> epoques;

  /// Regroupement des époques en périodes (DEC-112).
  final List<PeriodeContenu> periodes;
  final List<CategorieContenu> categories;
  final List<SourceContenu> sources;
  final List<PinContenu> pins;

  /// Un seul au MVP (DEC-13).
  final List<ParcoursContenu> parcours;
}

/// Lit l'instantané embarqué dans les ressources de l'app. Seul le chargeur
/// connaît le format du fichier ; les repositories (`data/`) l'adaptent.
class ChargeurContenu {
  ChargeurContenu({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  ContenuEmbarque? _cache;

  /// Charge une fois, puis sert le cache. Lève [ContenuIndisponible].
  Future<ContenuEmbarque> charger() async {
    final cache = _cache;
    if (cache != null) return cache;
    try {
      // Le cache est ici (`_cache`), pas dans l'AssetBundle : celui de
      // `rootBundle` survit d'un test de widget à l'autre et y garde un
      // chargement resté en suspens.
      final texte = await _bundle.loadString(
        cheminContenuEmbarque,
        cache: false,
      );
      return _cache = ContenuEmbarque.depuisJson(texte);
    } catch (e) {
      throw ContenuIndisponible('contenu embarqué illisible : $e');
    }
  }
}
