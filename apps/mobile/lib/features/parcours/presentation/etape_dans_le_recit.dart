import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/suivi_parcours.dart';
import 'continuer_parcours.dart';

/// En tête du récit d'une étape : « Étape n sur Y » (CAP-D2.5 R8). Vide hors
/// parcours, ou sur un autre lieu.
///
/// Le récit s'affiche, donc l'étape est lue, d'où qu'on l'ait ouvert
/// (CAP-D3.5 R4). C'est ici plutôt qu'au pied : le pied n'est construit que
/// si l'on descend jusqu'à lui.
class EnTeteEtape extends ConsumerStatefulWidget {
  const EnTeteEtape({super.key, required this.slug});

  final String slug;

  @override
  ConsumerState<EnTeteEtape> createState() => _EnTeteEtapeState();
}

class _EnTeteEtapeState extends ConsumerState<EnTeteEtape> {
  @override
  void initState() {
    super.initState();
    _marquerLue();
  }

  @override
  void didUpdateWidget(EnTeteEtape ancien) {
    super.didUpdateWidget(ancien);
    if (ancien.slug != widget.slug) _marquerLue();
  }

  void _marquerLue() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) ref.read(suiviParcoursProvider.notifier).lire(widget.slug);
  });

  @override
  Widget build(BuildContext context) {
    final etat = ref.watch(suiviParcoursProvider);
    final index = etat is EnCours ? etat.indexDe(widget.slug) : null;
    if (etat is! EnCours || index == null) return const SizedBox.shrink();
    return Text(
      'Étape ${index + 1} sur ${etat.progression.total}',
      style: TOK_TYPO_UI_MD.copyWith(color: TOK_COLOR_TEXTE_SECONDAIRE),
    );
  }
}

/// Au pied du récit d'une étape : ce qui vient ensuite, et l'action qui y
/// mène (CAP-D2.5 R8). Vide hors parcours, ou sur un autre lieu.
class SuiteEtape extends ConsumerWidget {
  const SuiteEtape({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final etat = ref.watch(suiviParcoursProvider);
    if (etat is! EnCours || etat.etape.pinSlug != slug) {
      return const SizedBox.shrink();
    }
    final suivante = etat.suivante;
    return Padding(
      padding: const EdgeInsets.only(bottom: TOK_SPACE_XL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (suivante != null) ...[
            Text(
              'La suite',
              style: TOK_TYPO_UI_MD.copyWith(color: TOK_COLOR_TEXTE_SECONDAIRE),
            ),
            const SizedBox(height: TOK_SPACE_XS),
            Text(suivante.titre, style: TOK_TYPO_DISPLAY_SM),
          ] else
            Text('C’était la dernière étape.', style: TOK_TYPO_DISPLAY_SM),
          const SizedBox(height: TOK_SPACE_MD),
          BoutonContinuer(etat: etat),
        ],
      ),
    );
  }
}
