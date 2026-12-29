import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/icones/icone.dart';
import '../../../core/router/route_names.dart';
import '../domain/suivi_parcours.dart';
import 'abandon_parcours.dart';
import 'rangee_etape.dart';

/// TOK-DUR-STANDARD et TOK-CRV-EASE-OUT (MOUVEMENT.md).
const _dureeStandard = Duration(milliseconds: 250);
const _courbeApparition = Cubic(0, 0, 0.2, 1);

/// Barre du parcours en cours (COMP-SURFACE-PERSISTANTE-PARCOURS), posée
/// au-dessus des onglets : elle survit au changement d'onglet et ramène au
/// parcours. Absente hors parcours, et sur l'écran du parcours en cours, qui
/// montre déjà la même chose.
class BarreParcours extends ConsumerWidget {
  const BarreParcours({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final etat = ref.watch(suiviParcoursProvider);
    final surEnCours = GoRouterState.of(context).uri.path
        .endsWith('/${RouteNames.parcoursEnCoursPath}');
    final reduit = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return AnimatedSize(
      duration: reduit ? Duration.zero : _dureeStandard,
      curve: _courbeApparition,
      alignment: Alignment.topCenter,
      child: etat is EnCours && !surEnCours
          ? _Barre(etat)
          : const SizedBox(width: double.infinity),
    );
  }
}

class _Barre extends ConsumerWidget {
  const _Barre(this.etat);

  final EnCours etat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = etat.progression;
    return Material(
      color: TOK_COLOR_BLANC_NARRATIF,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              hint: 'Revenir au parcours',
              // Annonce « Étape n sur Y » à chaque changement (R14).
              liveRegion: true,
              child: InkWell(
                hoverColor: Colors.transparent,
                highlightColor: TOK_COLOR_FOND_SECONDAIRE,
                onTap: () => context.goNamed(RouteNames.parcoursEnCours),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    TOK_SPACE_LG,
                    TOK_SPACE_SM,
                    TOK_SPACE_SM,
                    TOK_SPACE_SM,
                  ),
                  child: Row(
                    children: [
                      ExcludeSemantics(child: NumeroEtape(p.numero)),
                      const SizedBox(width: TOK_SPACE_MD),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              etat.parcours.titre,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TOK_TYPO_BODY_MD,
                            ),
                            Text(
                              'Étape ${p.numero} sur ${p.total} · '
                              '${etat.etape.titre}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TOK_TYPO_UI_SM.copyWith(
                                color: TOK_COLOR_TEXTE_SECONDAIRE,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Abandonner',
            icon: const IconeApp(Icone.uiFermeture),
            onPressed: () => proposerAbandon(context, ref),
          ),
          const SizedBox(width: TOK_SPACE_XS),
        ],
      ),
    );
  }
}
