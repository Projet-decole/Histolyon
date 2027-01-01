import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/widgets.dart';

import '../../../core/carte_dessinee/carte_dessinee.dart';
import '../../../core/trace/position_balade.dart';
import '../../../core/trace/projection.dart';
import '../domain/catalogue_parcours.dart';
import 'formats_parcours.dart';

/// La carte du parcours (CAP-D3.3 R3, DEC-124) : Lyon, son tracé et ses étapes
/// numérotées. Les mêmes signes que sur la carte : plein pour ce qui est fait,
/// clair et pointillé pour ce qui reste.
class VignetteTrace extends StatelessWidget {
  const VignetteTrace({
    super.key,
    required this.parcours,
    this.lues = const {},
    this.avancement = 0,
    this.marges = EdgeInsets.zero,
  });

  final Parcours parcours;

  /// Index des étapes lues.
  final Set<int> lues;

  /// Part du tracé en trait plein, en étapes.
  final double avancement;

  /// Ce qui couvre les bords de l'image (barre d'état).
  final EdgeInsets marges;

  @override
  Widget build(BuildContext context) => CarteDessinee(
    libelle: 'Carte du trajet, ${parcours.etapes.length} étapes',
    cadrage: [
      for (final e in parcours.etapes) ...[e.lieu, ...e.trace],
    ],
    segments: cheminsDe(parcours),
    avancement: avancement,
    marges: marges,
    reperes: [
      for (final (i, e) in parcours.etapes.indexed)
        (
          lieu: e.lieu,
          pleine: lues.contains(i),
          grande: false,
          signe: signeNumero(i + 1),
        ),
    ],
  );
}

/// Un chemin par paire d'étapes ; tout droit si le contenu n'en donne pas.
List<List<PointTrace>> cheminsDe(Parcours parcours) => [
  for (var i = 1; i < parcours.etapes.length; i++)
    cheminEntre(
      parcours.etapes[i - 1].lieu,
      parcours.etapes[i].trace,
      parcours.etapes[i].lieu,
    ),
];

/// « 40 min · 2,7 km · 5 étapes » : une mesure que le contenu ne donne pas est
/// absente.
class LigneMesures extends StatelessWidget {
  const LigneMesures(this.parcours, {super.key});

  final Parcours parcours;

  @override
  Widget build(BuildContext context) => Text(
    formaterMesures(parcours),
    style: TOK_TYPO_UI_MD.copyWith(color: TOK_COLOR_TEXTE_SECONDAIRE),
  );
}
