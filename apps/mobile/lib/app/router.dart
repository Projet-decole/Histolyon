import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/router/route_names.dart';
import '../features/carte/presentation/carte_routes.dart';
import '../features/immersion/presentation/immersion_routes.dart';
import '../features/parcours/presentation/barre_parcours.dart';
import '../features/parcours/presentation/etape_dans_le_recit.dart';
import '../features/parcours/presentation/parcours_routes.dart';
import '../features/pins/presentation/pins_routes.dart';
import '../features/profil/presentation/profil_routes.dart';
import 'carte_avec_parcours.dart';
import 'coquille.dart';

part 'router.g.dart';

/// Unique point d'assemblage des routes (AD-5) : `app/` importe les routes
/// exportées par chaque feature. Une feature n'a jamais besoin de modifier ce
/// fichier pour ajouter une sous-route : elle l'ajoute dans son propre
/// `<slug>_routes.dart`.
@riverpod
GoRouter appRouter(Ref ref) {
  return GoRouter(
    initialLocation: RouteNames.cartePath,
    routes: [
      // Les trois onglets, chacun avec sa propre pile de navigation.
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) =>
            Coquille(shell: shell, barre: const BarreParcours()),
        branches: [
          StatefulShellBranch(
            routes: carteRoutes(construire: (_) => const CarteAvecParcours()),
          ),
          StatefulShellBranch(routes: parcoursRoutes),
          StatefulShellBranch(routes: profilRoutes),
        ],
      ),
      // Écrans plein écran, au-dessus des onglets.
      ...pinsRoutes(
        ouverture: (slug, sinon) => OuvertureEtape(slug: slug, sinon: sinon),
        enTete: (slug) => EnTeteEtape(slug: slug),
        suite: (slug) => SuiteEtape(slug: slug),
      ),
      ...immersionRoutes,
    ],
  );
}
