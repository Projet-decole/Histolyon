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

  bool get premiere => throw UnimplementedError();
  bool get derniere => throw UnimplementedError();

  /// « Étape n sur Y ».
  int get numero => throw UnimplementedError();

  /// Rend l'étape [index] courante, sans la marquer vue (DEC-09).
  Progression aller(int index) => throw UnimplementedError();

  /// Marque l'étape [index] vue et la rend courante (R4).
  Progression voir(int index) => throw UnimplementedError();

  StatutEtape statutDe(int index) => throw UnimplementedError();
}
