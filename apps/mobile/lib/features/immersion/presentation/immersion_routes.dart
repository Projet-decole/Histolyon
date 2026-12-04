import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/route_names.dart';
import 'immersion_ecran.dart';

/// Routes exportées par la feature `immersion`. Seul `app/router.dart` les
/// assemble (AD-5). Ajouter ici les sous-routes de la feature.
/// La visionneuse s'ouvre en fondu sur la fiche (DEC-117) : TOK-DUR-STANDARD,
/// TOK-CRV-EASE-OUT (MOUVEMENT.md).
const _dureeFondu = Duration(milliseconds: 250);
const _courbeFondu = Cubic(0, 0, 0.2, 1);

final List<RouteBase> immersionRoutes = [
  GoRoute(
    path: RouteNames.modele3dPath,
    name: RouteNames.modele3d,
    pageBuilder: (context, state) {
      final q = state.uri.queryParameters;
      final ecran = Modele3dEcran(
        slug: state.pathParameters['slug']!,
        // Sans paramètres : repli sur env/local.json (code de la 106).
        modelUrl: q['chemin'] ?? const String.fromEnvironment('MODEL_3D_URL'),
        titre: q['titre'],
        sourceUrl: q['source'],
        attribution: q['attribution'],
        echelle: q['echelle'],
      );
      return CustomTransitionPage(
        key: state.pageKey,
        transitionDuration: _dureeFondu,
        reverseTransitionDuration: _dureeFondu,
        child: ecran,
        transitionsBuilder: (context, animation, _, enfant) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: _courbeFondu),
          child: enfant,
        ),
      );
    },
  ),
];
