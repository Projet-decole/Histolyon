import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/route_names.dart';
import 'pins_ecran.dart';

/// TOK-DUR-COURT et TOK-CRV-EASE-OUT (MOUVEMENT.md) : la fiche se pose sur
/// l'aperçu déplié, qui en a déjà l'en-tête ; seul le récit apparaît.
const _dureeCourte = Duration(milliseconds: 150);
const _courbeApparition = Cubic(0, 0, 0.2, 1);

/// Un morceau d'écran fourni par `app/` pour le pin donné.
typedef MorceauDePin = Widget Function(String slug);

/// Routes exportées par la feature `pins`. Seul `app/router.dart` les
/// assemble (AD-5). Ajouter ici les sous-routes de la feature.
List<RouteBase> pinsRoutes({
  OuvertureDePin? ouverture,
  MorceauDePin? enTete,
  MorceauDePin? suite,
}) => [
  GoRoute(
    path: RouteNames.pinPath,
    name: RouteNames.pin,
    // La fiche apparaît en fondu : elle prend le relais de l'aperçu déplié,
    // qui a déjà son fond et son en-tête (CAP-D2.4 vers CAP-D2.5).
    pageBuilder: (context, state) => CustomTransitionPage(
      key: state.pageKey,
      transitionDuration: _dureeCourte,
      reverseTransitionDuration: _dureeCourte,
      child: PinEcran(
        slug: state.pathParameters['slug']!,
        ouverture: ouverture,
        enTete: enTete?.call(state.pathParameters['slug']!),
        suite: suite?.call(state.pathParameters['slug']!),
      ),
      transitionsBuilder: (context, animation, _, enfant) => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: _courbeApparition),
        child: enfant,
      ),
    ),
  ),
];
