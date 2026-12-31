import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/carte/domain/parcours_sur_carte.dart';
import '../features/carte/presentation/carte_ecran.dart';
import '../features/parcours/domain/suivi_parcours.dart';
import '../features/parcours/presentation/panneau_parcours.dart';

/// La carte, avec le parcours en cours s'il y en a un (DEC-123). Les features
/// `carte` et `parcours` ne se connaissent pas : c'est ici que l'une est
/// traduite pour l'autre (AD-5).
class CarteAvecParcours extends ConsumerWidget {
  const CarteAvecParcours({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final etat = ref.watch(suiviParcoursProvider);
    if (etat is! EnCours) return const CarteEcran();
    return CarteEcran(
      parcours: ParcoursSurCarte(
        id: etat.parcours.id,
        courante: etat.progression.courante,
        etapes: [
          for (final (i, e) in etat.parcours.etapes.indexed)
            EtapeSurCarte(
              slug: e.pinSlug,
              titre: e.titre,
              lieu: e.lieu,
              trace: e.trace,
              lue: etat.progression.lues.contains(i),
            ),
        ],
      ),
      panneauParcours: const PanneauParcours(),
      onEtape: ref.read(suiviParcoursProvider.notifier).aller,
    );
  }
}
