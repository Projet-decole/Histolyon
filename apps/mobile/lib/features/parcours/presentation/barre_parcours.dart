import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/route_names.dart';
import '../domain/suivi_parcours.dart';
import 'rangee_etape.dart';

/// Barre du parcours en cours (COMP-SURFACE-PERSISTANTE-PARCOURS), au-dessus
/// des onglets Parcours et Profil : elle ramène à la carte, où le panneau du
/// parcours la remplace. Vide hors parcours.
class BarreParcours extends ConsumerWidget {
  const BarreParcours({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final etat = ref.watch(suiviParcoursProvider);
    if (etat is! EnCours) return const SizedBox.shrink();
    final p = etat.progression;
    return Material(
      color: TOK_COLOR_BLANC_NARRATIF,
      child: Semantics(
        button: true,
        hint: 'Revenir au parcours sur la carte',
        child: InkWell(
          hoverColor: Colors.transparent,
          highlightColor: TOK_COLOR_FOND_SECONDAIRE,
          onTap: () => context.goNamed(RouteNames.carte),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: TOK_SPACE_LG,
              vertical: TOK_SPACE_SM,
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
                        'Étape ${p.numero} sur ${p.total}',
                        style: TOK_TYPO_UI_SM.copyWith(
                          color: TOK_COLOR_TEXTE_SECONDAIRE,
                        ),
                      ),
                      Text(
                        etat.etape.titre,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TOK_TYPO_UI_LG,
                      ),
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
