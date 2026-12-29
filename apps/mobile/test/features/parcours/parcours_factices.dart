import 'package:mobile/core/models/failure.dart';
import 'package:mobile/features/parcours/data/parcours_embarque_repository.dart';

/// Repository factice : renvoie toujours le même résultat.
class RepositoryFactice implements ParcoursEmbarqueRepository {
  RepositoryFactice(this.resultat);

  Result<Parcours> resultat;
  int appels = 0;

  @override
  Future<Result<Parcours>> parcours() async {
    appels++;
    return resultat;
  }
}

/// Trois étapes ; seule la première a une introduction.
Parcours parcoursFactice({
  int? dureeMinutes = 40,
  int? distanceMetres = 2600,
  String? conclusion = 'Tu sauras ce qu’il y avait avant.',
}) => Parcours(
  id: 'par1',
  slug: 'parcours-fictif',
  titre: 'La ville qui recommence',
  teaser: 'À Lyon, un lieu a rarement une seule vie.',
  signature: 'Une histoire signée HistoLyon',
  densite: Densite.legere,
  epoques: const ['Époque moderne', 'XIXe siècle'],
  dureeMinutes: dureeMinutes,
  distanceMetres: distanceMetres,
  conclusion: conclusion,
  etapes: const [
    Etape(
      position: 1,
      pinId: 'p1',
      pinSlug: 'terreaux',
      titre: 'La place des Terreaux',
      categorie: 'Classique',
      categorieSlug: 'classique',
      epoque: 'Époque moderne',
      teaser: 'Sous tes pieds, un fossé.',
      introduction: 'Tout commence au ras du sol.',
    ),
    Etape(
      position: 2,
      pinId: 'p2',
      pinSlug: 'bourse',
      titre: 'Le palais de la Bourse',
      categorie: 'Architecture',
      categorieSlug: 'architecture',
      epoque: 'XIXe siècle',
      teaser: 'Cent soixante-douze fenêtres.',
    ),
    Etape(
      position: 3,
      pinId: 'p3',
      pinSlug: 'jacobins',
      titre: 'La fontaine des Jacobins',
      categorie: 'Architecture',
      categorieSlug: 'architecture',
      epoque: 'XIXe siècle',
      teaser: 'Quatre sirènes.',
    ),
  ],
);
