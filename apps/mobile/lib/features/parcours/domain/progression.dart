/// Les quatre états d'une étape dans la liste (CAP-D3.5 R8).
enum StatutEtape { vue, courante, aVenir, sautee }

/// Où l'on en est dans un parcours (CAP-D3.5) : immuable, sans dépendance.
/// Les étapes sont désignées par leur index, à partir de 0.
final class Progression {
  const Progression({
    required this.total,
    this.courante = 0,
    this.plusLoin = 0,
    this.vues = const {},
  });

  final int total;
  final int courante;

  /// L'étape la plus avancée atteinte : avant elle, une étape non vue a été
  /// passée ; après elle, elle est à venir.
  final int plusLoin;
  final Set<int> vues;

  bool get premiere => courante == 0;
  bool get derniere => courante == total - 1;

  /// « Étape n sur Y ».
  int get numero => courante + 1;

  /// Rend l'étape [index] courante, sans la marquer vue (DEC-09).
  Progression aller(int index) {
    final cible = index.clamp(0, total - 1);
    return Progression(
      total: total,
      courante: cible,
      plusLoin: cible > plusLoin ? cible : plusLoin,
      vues: vues,
    );
  }

  /// Marque l'étape [index] vue et la rend courante (R4).
  Progression voir(int index) {
    final p = aller(index);
    return Progression(
      total: total,
      courante: p.courante,
      plusLoin: p.plusLoin,
      vues: {...vues, p.courante},
    );
  }

  StatutEtape statutDe(int index) {
    if (index == courante) return StatutEtape.courante;
    if (vues.contains(index)) return StatutEtape.vue;
    return index < plusLoin ? StatutEtape.sautee : StatutEtape.aVenir;
  }
}
