import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/trace/position_balade.dart';
import '../features/carte/domain/parcours_sur_carte.dart';
import '../features/carte/presentation/carte_ecran.dart';
import '../features/parcours/domain/suivi_parcours.dart';
import '../features/parcours/presentation/panneau_parcours.dart';

/// La carte, avec le parcours en cours s'il y en a un (DEC-123). Les features
/// `carte` et `parcours` ne se connaissent pas : c'est ici que l'une est
/// traduite pour l'autre (AD-5).
class CarteAvecParcours extends ConsumerStatefulWidget {
  const CarteAvecParcours({super.key});

  @override
  ConsumerState<CarteAvecParcours> createState() => _CarteAvecParcoursState();
}

class _CarteAvecParcoursState extends ConsumerState<CarteAvecParcours> {
  /// Où l'on en est le long du parcours : la carte la fait avancer, le panneau
  /// la lit (DEC-125). Jamais libérée : la carte la remet à `null` en partant,
  /// après cet écran.
  final _position = ValueNotifier<PositionBalade?>(null);

  @override
  Widget build(BuildContext context) {
    final etat = ref.watch(suiviParcoursProvider);
    if (etat is! EnCours) return CarteEcran(position: _position);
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
      panneauParcours: PanneauParcours(position: _position),
      position: _position,
      onEtape: ref.read(suiviParcoursProvider.notifier).aller,
    );
  }
}
