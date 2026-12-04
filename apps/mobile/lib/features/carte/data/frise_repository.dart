import 'dart:math' as math;

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/contenu/chargeur_contenu.dart';
import '../../../core/contenu/chargeur_contenu_provider.dart';
import '../../../core/log/app_logger.dart';
import '../../../core/models/failure.dart';
import '../../../core/session/session_providers.dart';

part 'frise_repository.g.dart';

const _log = AppLogger('carte');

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

/// Partie visible de la frise, en époques (bornes non entières pendant un
/// élargissement ou une animation).
typedef FenetreFrise = ({double debut, double fin});

/// La frise du slider : époques ordonnées et périodes (CAP-D1.2).
final class FriseEpoques {
  const FriseEpoques({required this.epoques, required this.periodes});

  final List<EpoqueFrise> epoques;
  final List<PeriodeFrise> periodes;

  int get dernier => epoques.length - 1;

  /// Positions de [plage] ; `null` ou une époque inconnue : toute la frise.
  IndicesPlage indices(PlageEpoques? plage) {
    final toute = (depuis: 0, jusqua: dernier);
    if (plage == null) return toute;
    final depuis = epoques.indexWhere((e) => e.slug == plage.depuis);
    final jusqua = epoques.indexWhere((e) => e.slug == plage.jusqua);
    if (depuis < 0 || jusqua < 0 || depuis > jusqua) return toute;
    return (depuis: depuis, jusqua: jusqua);
  }

  PlageEpoques plage(int depuis, int jusqua) =>
      (depuis: epoques[depuis].slug, jusqua: epoques[jusqua].slug);

  /// La période qui contient toute la plage, ou `null` si elle déborde sur
  /// plusieurs périodes (titre estompé, carte de base : CAP-D1.2 R6).
  PeriodeFrise? periodeDe(int depuis, int jusqua) {
    final slugs = slugsDans(depuis, jusqua);
    for (final p in periodes) {
      if (slugs.every(p.epoques.contains)) return p;
    }
    return null;
  }

  List<String> slugsDans(int depuis, int jusqua) => [
    for (var i = depuis; i <= jusqua; i++) epoques[i].slug,
  ];

  /// Au-delà de ce nombre d'époques visibles, la frise affiche les noms des
  /// périodes plutôt que ceux des époques (CAP-D1.2 R12).
  static const seuilVueLarge = 6;

  /// Partie visible au repos : la plage, avec une époque de marge de chaque
  /// côté, sans sortir de la frise (CAP-D1.2 R12).
  FenetreFrise cadrer(int depuis, int jusqua) => (
    debut: math.max(0, depuis - 1).toDouble(),
    fin: math.min(dernier, jusqua + 1).toDouble(),
  );

  bool vueLarge(FenetreFrise fenetre) =>
      fenetre.fin - fenetre.debut + 1 > seuilVueLarge;

  /// Recule le bord de la fenêtre d'un côté seulement, l'autre restant fixe
  /// (CAP-D1.2 R13).
  FenetreFrise elargir(
    FenetreFrise fenetre, {
    required bool versLaFin,
    required double epoques,
  }) => versLaFin
      ? (
          debut: fenetre.debut,
          fin: math.min(dernier * 1.0, fenetre.fin + epoques),
        )
      : (debut: math.max(0.0, fenetre.debut - epoques), fin: fenetre.fin);

  /// Calage sur l'époque la plus proche (CAP-D1.2 R3).
  int caler(double position) => position.round().clamp(0, dernier);
}

/// Lit la frise du slider dans le contenu embarqué (DEC-04, DEC-112).
class FriseRepository {
  FriseRepository(this._chargeur);

  final ChargeurContenu _chargeur;

  Future<Result<FriseEpoques>> frise() async {
    try {
      final contenu = await _chargeur.charger();
      final epoques = [...contenu.epoques]
        ..sort((a, b) => a.ordre.compareTo(b.ordre));
      final periodes = [...contenu.periodes]
        ..sort((a, b) => a.ordre.compareTo(b.ordre));
      return Ok(
        FriseEpoques(
          epoques: [
            for (final e in epoques)
              EpoqueFrise(
                slug: e.slug,
                libelle: e.libelle,
                borneDebut: e.borneDebut,
                borneFin: e.borneFin,
              ),
          ],
          periodes: [
            for (final p in periodes)
              PeriodeFrise(
                slug: p.slug,
                libelle: p.libelle,
                epoques: p.epoques,
              ),
          ],
        ),
      );
    } catch (e, pile) {
      _log.erreur('lecture de la frise des époques', e, pile);
      return Err(InconnueFailure('$e'));
    }
  }
}

@riverpod
FriseRepository friseRepository(Ref ref) =>
    FriseRepository(ref.watch(chargeurContenuProvider));
