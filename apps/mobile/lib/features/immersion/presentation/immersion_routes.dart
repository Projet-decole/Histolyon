import 'package:go_router/go_router.dart';

import '../../../core/router/route_names.dart';
import 'immersion_ecran.dart';

/// Routes exportées par la feature `immersion`. Seul `app/router.dart` les
/// assemble (AD-5). Ajouter ici les sous-routes de la feature.
final List<RouteBase> immersionRoutes = [
  GoRoute(
    path: RouteNames.modele3dPath,
    name: RouteNames.modele3d,
    builder: (context, state) {
      final q = state.uri.queryParameters;
      return Modele3dEcran(
        slug: state.pathParameters['slug']!,
        // Sans paramètres : repli sur env/local.json (code de la 106).
        modelUrl: q['chemin'] ?? const String.fromEnvironment('MODEL_3D_URL'),
        titre: q['titre'],
        sourceUrl: q['source'],
        attribution: q['attribution'],
        echelle: q['echelle'],
      );
    },
  ),
];
