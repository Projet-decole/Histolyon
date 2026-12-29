import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/icones/icone.dart';
import '../../../core/router/route_names.dart';
import '../domain/suivi_parcours.dart';
import 'formats_parcours.dart';
import 'puce.dart';
import 'rangee_etape.dart';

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
    return Scaffold(body: SafeArea(child: _Bilan(etat)));
  }
}

class _Bilan extends StatelessWidget {
  const _Bilan(this.etat);

  final Termine etat;

  @override
  Widget build(BuildContext context) {
    final Termine(:parcours, :vues, :duree) = etat;
    final total = parcours.etapes.length;
    // Traversées pour de vrai : celles des étapes vues.
    final epoquesVues = {for (final i in vues) parcours.etapes[i].epoque};
    final epoques = parcours.epoques.where(epoquesVues.contains);
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        TOK_SPACE_LG,
        TOK_SPACE_XL,
        TOK_SPACE_LG,
        TOK_SPACE_XL,
      ),
      children: [
        const Center(child: _Sceau()),
        const SizedBox(height: TOK_SPACE_LG),
        Semantics(
          header: true,
          child: Text(
            vues.length == total ? 'Parcours achevé' : 'Fin du parcours',
            textAlign: TextAlign.center,
            style: TOK_TYPO_DISPLAY_LG,
          ),
        ),
        const SizedBox(height: TOK_SPACE_SM),
        Text(
          parcours.titre,
          textAlign: TextAlign.center,
          style: TOK_TYPO_DISPLAY_SM,
        ),
        if (parcours.conclusion case final conclusion?) ...[
          const SizedBox(height: TOK_SPACE_XL),
          _MotDeLaFin(conclusion),
        ],
        const SizedBox(height: TOK_SPACE_XL),
        Text('En chemin', style: TOK_TYPO_DISPLAY_SM),
        const SizedBox(height: TOK_SPACE_SM),
        Text(formaterVues(vues.length, total), style: TOK_TYPO_UI_LG),
        const SizedBox(height: TOK_SPACE_MD),
        const _Libelle('Durée totale'),
        Text(formaterTemps(duree), style: TOK_TYPO_UI_LG),
        if (epoques.isNotEmpty) ...[
          const SizedBox(height: TOK_SPACE_MD),
          const _Libelle('Époques traversées'),
          const SizedBox(height: TOK_SPACE_XS),
          Wrap(
            spacing: TOK_SPACE_SM,
            runSpacing: TOK_SPACE_SM,
            children: [for (final e in epoques) Puce(e)],
          ),
        ],
        const SizedBox(height: TOK_SPACE_LG),
        const Divider(),
        for (final (i, e) in parcours.etapes.indexed)
          RangeeEtape(
            etape: e,
            // Une étape sautée n'est pas cochée, et rien ne la montre du doigt.
            statut: vues.contains(i) ? StatutEtape.vue : null,
            onTap: () => context.pushNamed<void>(
              RouteNames.pin,
              pathParameters: {'slug': e.pinSlug},
            ),
          ),
        const Divider(),
        const SizedBox(height: TOK_SPACE_MD),
        FilledButton(
          onPressed: () => context.goNamed(RouteNames.parcours),
          child: const Text('Revenir au parcours'),
        ),
        const SizedBox(height: TOK_SPACE_SM),
        TextButton(
          onPressed: () {
            // L'onglet Parcours retrouve sa fiche, pas un vieux bilan.
            context.goNamed(RouteNames.parcours);
            context.goNamed(RouteNames.carte);
          },
          child: const Text('Retour à la carte'),
        ),
      ],
    );
  }
}

/// La grande coche de la maquette, décorative.
class _Sceau extends StatelessWidget {
  const _Sceau();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(color: TOK_COLOR_PRIMARY, shape: BoxShape.circle),
    child: Padding(
      padding: EdgeInsets.all(TOK_SPACE_LG),
      child: IconeApp(
        Icone.uiCheck,
        taille: TailleIcone.etatVide,
        couleur: TOK_COLOR_BLANC_NARRATIF,
      ),
    ),
  );
}

class _MotDeLaFin extends StatelessWidget {
  const _MotDeLaFin(this.conclusion);

  final String conclusion;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(TOK_SPACE_LG),
    decoration: BoxDecoration(
      color: TOK_COLOR_FOND_SECONDAIRE,
      borderRadius: BorderRadius.circular(TOK_RADIUS_MD),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Le mot de la fin', style: TOK_TYPO_DISPLAY_SM),
        const SizedBox(height: TOK_SPACE_SM),
        Text(conclusion, style: TOK_TYPO_BODY_LG),
      ],
    ),
  );
}

class _Libelle extends StatelessWidget {
  const _Libelle(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) => Text(
    texte,
    style: TOK_TYPO_UI_SM.copyWith(color: TOK_COLOR_TEXTE_SECONDAIRE),
  );
}
