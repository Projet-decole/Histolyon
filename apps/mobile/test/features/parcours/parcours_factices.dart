import 'package:mobile/core/models/failure.dart';
import 'package:mobile/features/parcours/data/parcours_embarque_repository.dart';

/// Repository factice : renvoie toujours le même résultat.
class RepositoryFactice implements ParcoursEmbarqueRepository {
  RepositoryFactice(this.resultat);

  Result<List<Parcours>> resultat;
  int appels = 0;

  @override
  Future<Result<List<Parcours>>> tous() async {
    appels++;
    return resultat;
  }
}

Etape etapeFactice({
  required int position,
  required String slug,
  String? pinId,
  String? titre,
  String categorie = 'Architecture',
  String epoque = 'XIXe siècle',
  String epoqueSlug = 'xixe_siecle',
  String teaser = 'Un teaser.',
  String? introduction,
}) => Etape(
  position: position,
  pinId: pinId ?? slug,
  pinSlug: slug,
  titre: titre ?? slug,
  categorie: categorie,
  categorieSlug: categorie.toLowerCase(),
  epoque: epoque,
  epoqueSlug: epoqueSlug,
  teaser: teaser,
  introduction: introduction,
  lieu: (lat: 45.767 - position / 1000, lon: 4.833),
  trace: position == 1
      ? const []
      : [
          (lat: 45.768 - position / 1000, lon: 4.833),
          (lat: 45.7675 - position / 1000, lon: 4.834),
          (lat: 45.767 - position / 1000, lon: 4.833),
        ],
);

/// Trois étapes ; seule la première a une introduction.
Parcours parcoursFactice({
  String id = 'par1',
  int? dureeMinutes = 40,
  int? distanceMetres = 2600,
  String teaser = 'À Lyon, un lieu a rarement une seule vie.',
  String? conclusion = 'Tu sauras ce qu’il y avait avant.',
  List<Etape>? etapes,
}) => Parcours(
  id: id,
  slug: 'parcours-fictif',
  titre: 'La ville qui recommence',
  teaser: teaser,
  signature: 'Une histoire signée HistoLyon',
  densite: Densite.legere,
  epoques: const ['Époque moderne', 'XIXe siècle'],
  dureeMinutes: dureeMinutes,
  distanceMetres: distanceMetres,
  conclusion: conclusion,
  etapes:
      etapes ??
      [
        etapeFactice(
          position: 1,
          pinId: 'p1',
          slug: 'terreaux',
          titre: 'La place des Terreaux',
          categorie: 'Classique',
          epoque: 'Époque moderne',
          epoqueSlug: 'epoque_moderne',
          teaser: 'Sous tes pieds, un fossé.',
          introduction: 'Tout commence au ras du sol.',
        ),
        etapeFactice(
          position: 2,
          pinId: 'p2',
          slug: 'bourse',
          titre: 'Le palais de la Bourse',
          teaser: 'Cent soixante-douze fenêtres.',
        ),
        etapeFactice(
          position: 3,
          pinId: 'p3',
          slug: 'jacobins',
          titre: 'La fontaine des Jacobins',
          teaser: 'Quatre sirènes.',
        ),
      ],
);
