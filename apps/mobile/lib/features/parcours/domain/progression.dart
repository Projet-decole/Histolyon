/// Où l'on en est dans un parcours (CAP-D3.5) : immuable, sans dépendance.
/// Les étapes sont désignées par leur index, à partir de 0.
final class Progression {
  const Progression({
    required this.total,
    this.courante = 0,
    this.lues = const {},
  });

  final int total;
  final int courante;
  final Set<int> lues;

  bool get derniere => courante == total - 1;
  bool get couranteLue => lues.contains(courante);

  /// « Étape n sur Y ».
  int get numero => courante + 1;

  /// Rend l'étape [index] courante, sans la marquer lue (DEC-09).
  Progression aller(int index) => Progression(
    total: total,
    courante: index.clamp(0, total - 1),
    lues: lues,
  );

  /// Marque l'étape [index] lue et la rend courante (CAP-D3.5 R4).
  Progression lire(int index) {
    final p = aller(index);
    return Progression(
      total: total,
      courante: p.courante,
      lues: {...lues, p.courante},
    );
  }
}
