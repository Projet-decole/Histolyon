import '../domain/fiche_parcours.dart';

/// « 40 min », « 1 h », « 1 h 05 ».
String formaterDuree(int minutes) {
  final h = minutes ~/ 60;
  final min = minutes % 60;
  if (h == 0) return '$min min';
  return min == 0 ? '$h h' : '$h h ${'$min'.padLeft(2, '0')}';
}

/// « 600 m », « 2,6 km ».
String formaterDistance(int metres) {
  if (metres < 1000) return '$metres m';
  final km = (metres / 1000).toStringAsFixed(1);
  return '${km.replaceFirst(RegExp(r'\.0$'), '').replaceFirst('.', ',')} km';
}

/// « Lecture légère », « Lecture moyenne », « Lecture dense » (MICROCOPY M9).
String libelleDensite(Densite densite) => switch (densite) {
  Densite.legere => 'Lecture légère',
  Densite.intermediaire => 'Lecture moyenne',
  Densite.dense => 'Lecture dense',
};

/// « 3 étapes vues sur 5 » (DEC-09).
String formaterVues(int vues, int total) =>
    vues > 1 ? '$vues étapes vues sur $total' : '$vues étape vue sur $total';

/// Temps passé, arrondi à la minute : « 1 h 05 », « Moins d’une minute ».
String formaterTemps(Duration duree) =>
    duree.inMinutes < 1 ? 'Moins d’une minute' : formaterDuree(duree.inMinutes);

/// « 29 décembre 2026 ».
String formaterDate(DateTime date) =>
    '${date.day == 1 ? '1er' : date.day} ${_mois[date.month - 1]} ${date.year}';

const _mois = [
  'janvier',
  'février',
  'mars',
  'avril',
  'mai',
  'juin',
  'juillet',
  'août',
  'septembre',
  'octobre',
  'novembre',
  'décembre',
];
