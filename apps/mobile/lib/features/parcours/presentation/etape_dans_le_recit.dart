import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/carte_dessinee/lieu_en_ouverture.dart';
import '../domain/suivi_parcours.dart';
import 'continuer_parcours.dart';
import 'rangee_etape.dart';
import 'vignette_trace.dart';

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
    return Padding(
      padding: const EdgeInsets.only(bottom: TOK_SPACE_XS),
      child: Text(
        'Étape ${index + 1} sur ${etat.progression.total}',
        style: TOK_TYPO_UI_MD.copyWith(color: TOK_COLOR_TEXTE_SECONDAIRE),
      ),
    );
  }
}

/// L'image d'ouverture du récit d'une étape (DEC-124) : le lieu avec son
/// numéro, le chemin qui y arrive et celui qui en part. [sinon] hors parcours,
/// ou sur un autre lieu.
class OuvertureEtape extends ConsumerWidget {
  const OuvertureEtape({super.key, required this.slug, required this.sinon});

  final String slug;
  final Widget sinon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final etat = ref.watch(suiviParcoursProvider);
    final index = etat is EnCours ? etat.indexDe(slug) : null;
    if (etat is! EnCours || index == null) return sinon;
    final etape = etat.parcours.etapes[index];
    return LieuEnOuverture(
      titre: etape.titre,
      lieu: etape.lieu,
      categorieSlug: etape.categorieSlug,
      numero: index + 1,
      segments: cheminsDe(etat.parcours),
      avancement: index.toDouble(),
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
    return Container(
      margin: const EdgeInsets.only(bottom: TOK_SPACE_XXL),
      padding: const EdgeInsets.all(TOK_SPACE_LG),
      decoration: BoxDecoration(
        color: TOK_COLOR_BLANC_NARRATIF,
        borderRadius: BorderRadius.circular(TOK_RADIUS_XXL),
        boxShadow: const [TOK_SHADOW_SM],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (suivante != null)
            Row(
              children: [
                NumeroEtape(suivante.position, plein: false),
                const SizedBox(width: TOK_SPACE_MD),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'La suite',
                        style: TOK_TYPO_UI_SM.copyWith(
                          color: TOK_COLOR_TEXTE_SECONDAIRE,
                        ),
                      ),
                      Text(suivante.titre, style: TOK_TYPO_DISPLAY_SM),
                    ],
                  ),
                ),
              ],
            )
          else
            Text('C’était la dernière étape.', style: TOK_TYPO_DISPLAY_SM),
          const SizedBox(height: TOK_SPACE_LG),
          BoutonContinuer(etat: etat),
        ],
      ),
    );
  }
}
