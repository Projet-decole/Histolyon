import 'dart:ui' show Offset;

import 'pins_visibles.dart';

/// Distance entre deux points d'ancrage, en points logiques, sous laquelle
/// deux pastilles se chevaucheraient : une zone de toucher (DEC-114).
const double distanceRegroupement = 48;

/// Un pin et sa position à l'écran.
typedef PinPlace = ({PinCarte pin, Offset ecran});

/// Un pin seul, ou un cluster de pins proches (COMP-CLUSTER-DENSITE).
final class GroupePins {
  GroupePins(this.pins);

  final List<PinCarte> pins;

  bool get estCluster => pins.length > 1;

  /// Centre géographique : moyenne des pins du groupe.
  double get lat =>
      pins.map((p) => p.lat).reduce((a, b) => a + b) / pins.length;
  double get lon =>
      pins.map((p) => p.lon).reduce((a, b) => a + b) / pins.length;
}

/// Regroupe les pins dont les pastilles se chevaucheraient à l'écran
/// (CAP-D2.1 R9, DEC-114). Glouton, dans l'ordre reçu : chaque pin rejoint le
/// premier groupe dont l'ancre est à moins de [distanceRegroupement], sinon
/// en ouvre un. Avec [actif] à faux (zoom maximal), chaque pin reste seul.
List<GroupePins> regrouper(List<PinPlace> places, {bool actif = true}) {
  final groupes = <({Offset ancre, List<PinCarte> pins})>[];
  for (final p in places) {
    final proche = actif
        ? groupes
              .where((g) => (g.ancre - p.ecran).distance < distanceRegroupement)
              .firstOrNull
        : null;
    if (proche == null) {
      groupes.add((ancre: p.ecran, pins: [p.pin]));
    } else {
      proche.pins.add(p.pin);
    }
  }
  return [for (final g in groupes) GroupePins(g.pins)];
}

/// Compteur d'un cluster : le nombre exact jusqu'à 99, puis « 99+ »
/// (QO-503, DEC-114).
String libelleCompteur(int nombre) => nombre > 99 ? '99+' : '$nombre';
