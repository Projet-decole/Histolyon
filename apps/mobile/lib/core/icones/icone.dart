import 'package:flutter/widgets.dart';

/// Icônes de l'app (ICONES.md) : Lucide 1.21.0 et deux icônes maison.
enum Icone {
  catClassique,
  catAnecdote,
  catMuseeInstitution,
  catPersonne,
  catEvenement,
  catLieuDisparu,
  catVieQuotidienne,
  catArchitecture,
  catNatureGeographie,
  catPatrimoineVivant,
  catGastronomie,
  uiRetour,
  uiFermeture,
  uiLieu,
  uiCalendrier,
  uiSucces,
  uiErreur,
  uiInfo,
  uiCheck,
  uiChargement,
  uiOffline,
  uiSectionCarte,
  uiSectionParcours,
  uiSectionProfil,
  uiLienExterne,
  uiDuree,
  uiDistance,
  uiEtapes,
  uiFavori,
  uiSupprimer,
  uiLeSaviezVous;

  String get chemin => throw UnimplementedError();
  String cheminPour(TailleIcone taille) => throw UnimplementedError();
}

/// Tailles d'icône (ICONES.md R2).
enum TailleIcone {
  xs,
  md,
  lg;

  double get pixels => throw UnimplementedError();
}

/// Une icône de la charte, à la couleur héritée du contexte (R1, R3).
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
  Widget build(BuildContext context) => throw UnimplementedError();
}
