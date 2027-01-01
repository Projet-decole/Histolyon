import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/trace/position_balade.dart';
import '../domain/parcours_sur_carte.dart';
import '../domain/tuiles_carte.dart';
import 'carte_maplibre.dart';
import 'style_carte.dart';

/// Construit la carte à partir de son style. Remplaçable dans un test de
/// widget, où la vue native de MapLibre ne s'instancie pas.
typedef ConstructeurCarte = Widget Function(String style);

/// Fond de l'écran Carte (CAP-D1.1) : la carte de Lyon dès que le fichier de
/// tuiles est prêt.
class FondCarte extends ConsumerWidget {
  const FondCarte({
    super.key,
    this.constructeur,
    this.parcours,
    this.onEtape,
    this.basOccupe,
    this.position,
  });

  final ConstructeurCarte? constructeur;

  /// Voir [CarteMapLibre].
  final ParcoursSurCarte? parcours;
  final ValueChanged<int>? onEtape;
  final ValueListenable<double>? basOccupe;
  final ValueNotifier<PositionBalade?>? position;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(sourcesCarteProvider)) {
        AsyncData(:final value) =>
          constructeur?.call(styleCarte(value)) ??
              CarteMapLibre(
                style: styleCarte(value),
                parcours: parcours,
                onEtape: onEtape,
                basOccupe: basOccupe,
                position: position,
              ),
        // Sans tuiles (fichier absent du build) : la carte n'existe pas,
        // mais l'écran reste utilisable (slider, onglets).
        AsyncError() => Center(
          child: Text(
            'Le fond de carte est indisponible.',
            style: TOK_TYPO_UI_MD.copyWith(color: TOK_COLOR_TEXTE_SECONDAIRE),
          ),
        ),
        // Copie des tuiles au premier lancement : le fond reste vide.
        _ => const SizedBox.expand(),
      };
}
