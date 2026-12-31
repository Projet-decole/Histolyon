import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/route_names.dart';
import 'carte_ecran.dart';

/// Routes exportées par la feature `carte`. Seul `app/router.dart` les
/// assemble (AD-5). Ajouter ici les sous-routes de la feature.
///
/// [construire] : `app/` y branche le parcours en cours, que la carte ne
/// connaît pas.
List<RouteBase> carteRoutes({WidgetBuilder construire = _carteSeule}) => [
  GoRoute(
    path: RouteNames.cartePath,
    name: RouteNames.carte,
    builder: (context, state) => construire(context),
  ),
];

Widget _carteSeule(BuildContext context) => const CarteEcran();
