import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Icônes de l'app (ICONES.md) : Lucide 1.21.0, au trait de 1,5 de la
/// charte (R1), et deux icônes maison (lieu disparu, architecture). Chaque
/// valeur porte le nom de son fichier dans `assets/icones/`, tiré de son
/// identifiant `ICN-…`.
enum Icone {
  catClassique('cat-classique'),
  catAnecdote('cat-anecdote'),
  catMuseeInstitution('cat-musee-institution'),
  catPersonne('cat-personne'),
  catEvenement('cat-evenement'),
  catLieuDisparu('cat-lieu-disparu'),
  catVieQuotidienne('cat-vie-quotidienne'),
  catArchitecture('cat-architecture'),
  catNatureGeographie('cat-nature-geographie'),
  catPatrimoineVivant('cat-patrimoine-vivant'),
  catGastronomie('cat-gastronomie'),
  uiRetour('ui-retour'),
  uiFermeture('ui-fermeture'),
  uiLieu('ui-lieu'),
  uiCalendrier('ui-calendrier'),
  uiSucces('ui-succes'),
  uiErreur('ui-erreur'),
  uiInfo('ui-info'),
  uiCheck('ui-check'),
  uiChargement('ui-chargement'),
  uiOffline('ui-offline'),
  uiSectionCarte('ui-section-carte'),
  uiSectionParcours('ui-section-parcours'),
  uiSectionProfil('ui-section-profil'),
  uiAgrandir('ui-agrandir'),
  uiDerouler('ui-derouler'),
  uiLienExterne('ui-lien-externe'),
  uiDuree('ui-duree'),
  uiDistance('ui-distance'),
  uiEtapes('ui-etapes'),
  uiFavori('ui-favori'),
  uiSupprimer('ui-supprimer'),
  uiLeSaviezVous('ui-le-saviez-vous');

  const Icone(this.fichier);

  final String fichier;

  /// L'icône d'une catégorie de pin d'après son slug (`content/categories`),
  /// ou `null` pour une catégorie inconnue.
  static Icone? pourCategorie(String slug) => switch (slug) {
    'classique' => catClassique,
    'anecdote' => catAnecdote,
    'musee_institution' => catMuseeInstitution,
    'personne' => catPersonne,
    'evenement' => catEvenement,
    'lieu_disparu' => catLieuDisparu,
    'vie_quotidienne' => catVieQuotidienne,
    'architecture' => catArchitecture,
    'nature_geographie' => catNatureGeographie,
    'patrimoine_vivant_traditions' => catPatrimoineVivant,
    'gastronomie' => catGastronomie,
    _ => null,
  };

  /// Une icône de catégorie de pin (elle a un dessin dédié en 14 px).
  bool get estCategorie => fichier.startsWith('cat-');

  String get chemin => 'assets/icones/$fichier.svg';

  /// En 14 px, les catégories prennent leur dessin au trait de 2 (R2).
  String cheminPour(TailleIcone taille) =>
      taille == TailleIcone.xs && estCategorie
      ? 'assets/icones/xs/$fichier.svg'
      : chemin;
}

/// Tailles d'icône (ICONES.md R2) : XS dans un pin, MD dans un chip, LG pour
/// l'interface, et l'illustration d'un état vide.
enum TailleIcone {
  xs(TOK_SPACE_LG - TOK_SPACE_XS / 2),
  md(TOK_SPACE_XL - TOK_SPACE_XS),
  lg(TOK_SPACE_XL),
  etatVide(TOK_SPACE_XXXL);

  const TailleIcone(this.pixels);

  final double pixels;
}

/// Une icône de la charte. Sa couleur est héritée du contexte (`IconTheme`,
/// R1, R3) comme une icône Flutter : la nav bar la passe en terracotta ou en
/// sable selon l'état. Sans [libelle], l'icône est décorative et reste
/// muette pour le lecteur d'écran.
class IconeApp extends StatelessWidget {
  const IconeApp(
    this.icone, {
    super.key,
    this.taille = TailleIcone.lg,
    this.couleur,
    this.libelle,
  });

  final Icone icone;
  final TailleIcone taille;
  final Color? couleur;
  final String? libelle;

  @override
  Widget build(BuildContext context) {
    final teinte =
        couleur ?? IconTheme.of(context).color ?? TOK_COLOR_TEXTE_PRINCIPAL;
    final dessin = SvgPicture.asset(
      icone.cheminPour(taille),
      width: taille.pixels,
      height: taille.pixels,
      colorFilter: ColorFilter.mode(teinte, BlendMode.srcIn),
      excludeFromSemantics: true,
    );
    final boite = SizedBox.square(dimension: taille.pixels, child: dessin);
    final libelle = this.libelle;
    return libelle == null
        ? boite
        : Semantics(label: libelle, image: true, child: boite);
  }
}

/// Licence ISC de Lucide, affichée dans la page des licences de l'app.
void enregistrerLicenceIcones() {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'Lucide',
    ], await rootBundle.loadString('assets/icones/LICENSE-lucide.txt'));
  });
}
