import '../../../core/contenu/chargeur_contenu.dart';
import '../../../core/models/failure.dart';
import '../../../core/session/session_providers.dart';

/// Une époque, position du slider (DEC-112).
final class EpoqueFrise {
  const EpoqueFrise({
    required this.slug,
    required this.libelle,
    required this.borneDebut,
    required this.borneFin,
  });

  final String slug;
  final String libelle;
  final int borneDebut;
  final int borneFin;
}

/// Une période : regroupe des époques contiguës, donne le titre du slider et
/// l'apparence de la carte (DEC-112).
final class PeriodeFrise {
  const PeriodeFrise({
    required this.slug,
    required this.libelle,
    required this.epoques,
  });

  final String slug;
  final String libelle;

  /// Slugs de ses époques, dans l'ordre du slider.
  final List<String> epoques;
}

/// Positions d'une plage sur la frise (indices des époques).
typedef IndicesPlage = ({int depuis, int jusqua});

/// La frise du slider : époques ordonnées et périodes (CAP-D1.2).
final class FriseEpoques {
  const FriseEpoques({required this.epoques, required this.periodes});

  final List<EpoqueFrise> epoques;
  final List<PeriodeFrise> periodes;

  IndicesPlage indices(PlageEpoques? plage) => throw UnimplementedError();

  PlageEpoques plage(int depuis, int jusqua) => throw UnimplementedError();

  PeriodeFrise? periodeDe(int depuis, int jusqua) => throw UnimplementedError();

  List<String> slugsDans(int depuis, int jusqua) => throw UnimplementedError();

  int caler(double position) => throw UnimplementedError();
}

/// Lit la frise du slider dans le contenu embarqué (DEC-04, DEC-112).
class FriseRepository {
  FriseRepository(this._chargeur);

  // ignore: unused_field
  final ChargeurContenu _chargeur;

  Future<Result<FriseEpoques>> frise() => throw UnimplementedError();
}
