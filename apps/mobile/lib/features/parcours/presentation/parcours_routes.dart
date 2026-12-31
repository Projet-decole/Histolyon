import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/route_names.dart';
import 'fiche_parcours_ecran.dart';
import 'fin_parcours_ecran.dart';
import 'parcours_ecran.dart';

/// Routes exportées par la feature `parcours`. Seul `app/router.dart` les
/// assemble (AD-5). Ajouter ici les sous-routes de la feature.
final List<RouteBase> parcoursRoutes = [
  GoRoute(
    path: RouteNames.parcoursPath,
    name: RouteNames.parcours,
    builder: (context, state) => const ParcoursEcran(),
    routes: [
      GoRoute(
        path: RouteNames.parcoursFichePath,
        name: RouteNames.parcoursFiche,
        builder: (context, state) =>
            FicheParcoursEcran(slug: state.pathParameters['slug']!),
      ),
      GoRoute(
        path: RouteNames.parcoursFinPath,
        name: RouteNames.parcoursFin,
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          transitionDuration: dureeFin(context),
          transitionsBuilder: (context, animation, _, child) => FadeTransition(
            opacity: animation.drive(CurveTween(curve: courbeFin)),
            child: child,
          ),
          child: const FinParcoursEcran(),
        ),
      ),
    ],
  ),
];
