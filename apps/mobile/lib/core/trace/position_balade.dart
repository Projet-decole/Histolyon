import 'projection.dart';

/// Où l'on en est le long d'un parcours, pendant un trajet d'une étape à une
/// autre (TOK-CHO-TRAJET-ETAPE, DEC-125). La carte la fait avancer ; le tracé,
/// les pins et le panneau la lisent. `null` quand aucune carte ne la mène : on
/// est alors sur l'étape courante.
final class PositionBalade {
  const PositionBalade({
    required this.avancement,
    required this.depart,
    required this.cible,
    required this.part,
    required this.temps,
    this.depuisArrivee,
  });

  /// Au repos sur [etape].
  const PositionBalade.posee(int etape)
    : avancement = etape + 0.0,
      depart = etape + 0.0,
      cible = etape,
      part = 1,
      temps = 0,
      depuisArrivee = null;

  /// Compté en étapes : 1,5 veut dire « à mi-chemin de la 2e et de la 3e ».
  final double avancement;

  /// Avancement au début du trajet.
  final double depart;

  /// Index de l'étape visée.
  final int cible;

  /// Part du trajet parcourue, de 0 à 1.
  final double part;

  /// Secondes depuis le début du trajet.
  final double temps;

  /// Secondes depuis que le tracé touche le pin ; `null` avant, et au repos.
  final double? depuisArrivee;
}

/// A-t-on atteint l'étape [courante] ?
bool estArrive(PositionBalade? p, int courante) =>
    p == null || p.cible == courante && p.part >= 1;

/// Part faite du trajet vers l'étape [courante].
double partVers(PositionBalade? p, int courante) => p == null
    ? 1
    : p.cible == courante
    ? p.part
    : 0;

/// Le chemin dessiné entre deux lieux : l'itinéraire [trace] s'arrête à la rue
/// la plus proche, il est prolongé jusqu'aux pins (DEC-125). Tout droit si le
/// contenu n'en donne pas.
List<PointTrace> cheminEntre(
  PointTrace depuis,
  List<PointTrace> trace,
  PointTrace vers,
) => [
  depuis,
  for (final (i, p) in trace.indexed)
    if (!(i == 0 && p == depuis || i == trace.length - 1 && p == vers)) p,
  vers,
];
