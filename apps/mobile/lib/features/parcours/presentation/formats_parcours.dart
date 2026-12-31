import '../domain/catalogue_parcours.dart';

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

/// « 40 min · 2,7 km · 5 étapes ».
String formaterMesures(Parcours parcours) => [
  if (parcours.dureeMinutes case final m?) formaterDuree(m),
  if (parcours.distanceMetres case final m?) formaterDistance(m),
  '${parcours.etapes.length} étapes',
].join(' · ');

/// « Lecture légère », « Lecture moyenne », « Lecture dense » (MICROCOPY M9).
/// Affichée quand il y aura plusieurs parcours à comparer (DEC-124).
String libelleDensite(Densite densite) => switch (densite) {
  Densite.legere => 'Lecture légère',
  Densite.intermediaire => 'Lecture moyenne',
  Densite.dense => 'Lecture dense',
};

/// « 3 histoires lues sur 5 » (DEC-09, DEC-123).
String formaterLues(int lues, int total) => lues > 1
    ? '$lues histoires lues sur $total'
    : '$lues histoire lue sur $total';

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
