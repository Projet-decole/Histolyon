import 'package:flutter/widgets.dart';

/// Durées et courbes de MOUVEMENT.md, pour les animations de la carte.

/// TOK-DUR-COURT : changement d'état d'un bouton, d'un pin.
const dureeCourte = Duration(milliseconds: 150);

/// TOK-DUR-STANDARD : aperçu de pin, recadrage léger, calage.
const dureeStandard = Duration(milliseconds: 250);

/// TOK-DUR-LONG : ouverture de la consultation approfondie.
const dureeLongue = Duration(milliseconds: 400);

/// TOK-CRV-EASE-OUT : apparitions et calage.
const courbeApparition = Cubic(0, 0, 0.2, 1);

/// TOK-CRV-EASE-IN-OUT : bascules, d'une étape à l'autre.
const courbeBascule = Cubic(0.4, 0, 0.2, 1);

/// TOK-CRV-EASE-IN : disparitions.
const courbeDisparition = Cubic(0.4, 0, 1, 1);

/// TOK-CRV-SPRING-DOUX : arrivée d'une surface, sans rebond.
const ressortDoux = SpringDescription(mass: 1, stiffness: 170, damping: 26);

/// Mouvement réduit (MOUVEMENT.md R4) : les durées longues deviennent
/// standard, les durées standard deviennent courtes.
bool mouvementReduit(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

Duration dureeAdaptee(BuildContext context, Duration duree) {
  if (!mouvementReduit(context)) return duree;
  if (duree >= dureeLongue) return dureeStandard;
  if (duree >= dureeStandard) return dureeCourte;
  return duree;
}
