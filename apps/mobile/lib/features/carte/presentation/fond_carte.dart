import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/tuiles_carte.dart';
import 'carte_maplibre.dart';
import 'style_carte_provisoire.dart';

/// Construit la carte à partir de son style. Remplaçable dans un test de
/// widget, où la vue native de MapLibre ne s'instancie pas.
typedef ConstructeurCarte = Widget Function(String style);

Widget _carteMapLibre(String style) => CarteMapLibre(style: style);

/// Fond de l'écran Carte (CAP-D1.1) : la carte de Lyon dès que le fichier de
/// tuiles est prêt.
class FondCarte extends ConsumerWidget {
  const FondCarte({super.key, this.constructeur = _carteMapLibre});

  final ConstructeurCarte constructeur;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(cheminTuilesProvider)) {
        AsyncData(:final value) => constructeur(styleProvisoire(value)),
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
