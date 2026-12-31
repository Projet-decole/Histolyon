import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/route_names.dart';
import '../domain/catalogue_parcours.dart';
import '../domain/suivi_parcours.dart';
import 'erreur_parcours.dart';
import 'vignette_trace.dart';

/// L'onglet Parcours (CAP-D3.2, DEC-123) : une carte par parcours publié, qui
/// ouvre sa fiche.
class ParcoursEcran extends ConsumerWidget {
  const ParcoursEcran({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final parcours = ref.watch(catalogueParcoursProvider);
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                TOK_SPACE_LG,
                TOK_SPACE_XL,
                TOK_SPACE_LG,
                TOK_SPACE_SM,
              ),
              child: Semantics(
                header: true,
                child: Text('Parcours', style: TOK_TYPO_DISPLAY_XL),
              ),
            ),
            Expanded(
              child: switch (parcours) {
                AsyncData(:final value) when value.isEmpty => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(TOK_SPACE_XL),
                    child: Text(
                      'Aucun parcours pour l’instant.',
                      textAlign: TextAlign.center,
                      style: TOK_TYPO_BODY_MD.copyWith(
                        color: TOK_COLOR_TEXTE_SECONDAIRE,
                      ),
                    ),
                  ),
                ),
                AsyncData(:final value) => ListView.separated(
                  padding: const EdgeInsets.all(TOK_SPACE_LG),
                  itemCount: value.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: TOK_SPACE_LG),
                  itemBuilder: (_, i) => _CarteParcours(value[i]),
                ),
                AsyncError() => ErreurParcours(
                  onReessayer: () => ref.invalidate(catalogueParcoursProvider),
                ),
                _ => const Center(child: CircularProgressIndicator()),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _CarteParcours extends ConsumerWidget {
  const _CarteParcours(this.parcours);

  final Parcours parcours;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final etat = ref.watch(suiviParcoursProvider);
    final enCours = etat is EnCours && etat.parcours.id == parcours.id
        ? etat.progression
        : null;
    return Semantics(
      button: true,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: TOK_COLOR_BLANC_NARRATIF,
          borderRadius: BorderRadius.circular(TOK_RADIUS_XXL),
          boxShadow: const [TOK_SHADOW_MD],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            hoverColor: Colors.transparent,
            highlightColor: TOK_COLOR_FOND_SECONDAIRE,
            onTap: () => context.goNamed(
              RouteNames.parcoursFiche,
              pathParameters: {'slug': parcours.slug},
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AspectRatio(
                  aspectRatio: 4 / 3,
                  child: VignetteTrace(
                    parcours: parcours,
                    lues: enCours?.lues ?? const {},
                    avancement: enCours?.courante.toDouble() ?? 0,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(TOK_SPACE_LG),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(parcours.titre, style: TOK_TYPO_DISPLAY_MD),
                      const SizedBox(height: TOK_SPACE_SM),
                      LigneMesures(parcours),
                      if (enCours != null) ...[
                        const SizedBox(height: TOK_SPACE_SM),
                        Text(
                          'En cours, étape ${enCours.numero} sur '
                          '${enCours.total}',
                          style: TOK_TYPO_UI_MD.copyWith(
                            color: TOK_COLOR_PRIMARY_FONCE,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
