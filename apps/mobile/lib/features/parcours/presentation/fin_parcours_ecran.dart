import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/carte_dessinee/page_sur_carte.dart';
import '../../../core/router/route_names.dart';
import '../domain/suivi_parcours.dart';
import 'formats_parcours.dart';
import 'rangee_etape.dart';
import 'vignette_trace.dart';

/// TOK-DUR-LONG et TOK-CRV-EASE-OUT, ramenée à TOK-DUR-STANDARD si les
/// animations sont réduites (MOUVEMENT.md, R4). Un simple fondu, avec ou
/// sans réduction des animations : la forme de l'animation d'aboutissement
/// n'est pas choisie (QO-805).
Duration dureeFin(BuildContext context) =>
    Duration(milliseconds: MediaQuery.disableAnimationsOf(context) ? 250 : 400);
const courbeFin = Cubic(0, 0, 0.2, 1);

/// Le bilan du parcours (CAP-D3.9, ECR-PARCOURS-FIN-CELEBRATION) : ce qui a
/// été vu, sans reproche pour le reste (DEC-09). Il ne se ferme jamais seul.
class FinParcoursEcran extends ConsumerWidget {
  const FinParcoursEcran({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final etat = ref.watch(suiviParcoursProvider);
    if (etat is! Termine) {
      // Lien direct, ou parcours recommencé : rien à montrer ici.
      if (TickerMode.valuesOf(context).enabled) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) context.goNamed(RouteNames.parcours);
        });
      }
      return const Scaffold();
    }
    return Scaffold(body: _Bilan(etat));
  }
}

/// Part de l'écran prise par la carte du parcours.
const _partCarte = 0.28;

class _Bilan extends StatelessWidget {
  const _Bilan(this.etat);

  final Termine etat;

  @override
  Widget build(BuildContext context) {
    final Termine(:parcours, :lues) = etat;
    final total = parcours.etapes.length;
    final discret = TOK_TYPO_UI_MD.copyWith(color: TOK_COLOR_TEXTE_SECONDAIRE);
    return PageSurCarte(
      part: _partCarte,
      retour: false,
      ouverture: VignetteTrace(
        parcours: parcours,
        lues: lues,
        avancement: total - 1,
        marges: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
      ),
      action: FilledButton(
        onPressed: () {
          // L'onglet Parcours retrouve sa liste, pas un vieux bilan.
          context.goNamed(RouteNames.parcours);
          context.goNamed(RouteNames.carte);
        },
        child: const Text('Retour à la carte'),
      ),
      enfants: [
        Text(parcours.titre, style: discret),
        const SizedBox(height: TOK_SPACE_XS),
        Semantics(
          header: true,
          child: Text(
            lues.length == total ? 'Parcours achevé' : 'Fin du parcours',
            style: TOK_TYPO_DISPLAY_XL,
          ),
        ),
        const SizedBox(height: TOK_SPACE_XS),
        Text(formaterLues(lues.length, total), style: discret),
        if (parcours.conclusion case final conclusion?) ...[
          const SizedBox(height: TOK_SPACE_LG),
          Text(conclusion, style: TOK_TYPO_BODY_LG),
        ],
        const SizedBox(height: TOK_SPACE_LG),
        for (final (i, e) in parcours.etapes.indexed)
          RangeeEtape(
            etape: e,
            // Une étape non lue n'est pas cochée, et rien ne la montre du doigt.
            lue: lues.contains(i),
            suivie: i < total - 1,
            onTap: () => context.pushNamed<void>(
              RouteNames.pin,
              pathParameters: {'slug': e.pinSlug},
            ),
          ),
      ],
    );
  }
}
