import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/navigation/bouton_retour.dart';
import '../../../core/router/route_names.dart';
import '../domain/suivi_parcours.dart';
import 'abandon_parcours.dart';
import 'rangee_etape.dart';

/// Le parcours en cours, en pas à pas manuel (CAP-D3.5,
/// ECR-PARCOURS-EN-COURS-TERRAIN) : l'étape courante, les gestes pour
/// avancer, et la liste. Ni position ni permission (DEC-05).
class ParcoursEnCoursEcran extends ConsumerWidget {
  const ParcoursEnCoursEcran({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final etat = ref.watch(suiviParcoursProvider);
    if (etat is! EnCours) {
      // Terminé : le bilan. Abandonné, ou lien direct sans parcours : la fiche.
      // Seulement si l'onglet est à l'écran : abandonner depuis la carte ne
      // doit pas en faire sortir.
      if (TickerMode.valuesOf(context).enabled) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!context.mounted) return;
          if (etat is Termine) {
            HapticFeedback.heavyImpact(); // TOK-HAP-NET
            context.goNamed(RouteNames.parcoursFin);
          } else {
            context.goNamed(RouteNames.parcours);
          }
        });
      }
      return const Scaffold();
    }
    return Scaffold(
      appBar: AppBar(leading: const BoutonRetour()),
      body: _EnCours(etat),
    );
  }
}

class _EnCours extends ConsumerWidget {
  const _EnCours(this.etat);

  final EnCours etat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final suivi = ref.read(suiviParcoursProvider.notifier);
    final p = etat.progression;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        TOK_SPACE_LG,
        TOK_SPACE_SM,
        TOK_SPACE_LG,
        TOK_SPACE_XL,
      ),
      children: [
        Text(etat.parcours.titre, style: TOK_TYPO_DISPLAY_MD),
        const SizedBox(height: TOK_SPACE_SM),
        Semantics(
          liveRegion: true,
          child: Text(
            'Étape ${p.numero} sur ${p.total}',
            style: TOK_TYPO_UI_LG.copyWith(color: TOK_COLOR_TEXTE_SECONDAIRE),
          ),
        ),
        const SizedBox(height: TOK_SPACE_LG),
        _EtapeCourante(
          etat.etape,
          onOuvrir: () => _ouvrir(context, suivi, p.courante),
        ),
        const SizedBox(height: TOK_SPACE_LG),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: p.premiere ? null : suivi.precedente,
                child: const Text(
                  'Étape précédente',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            const SizedBox(width: TOK_SPACE_SM),
            Expanded(
              child: FilledButton(
                // La dernière étape s'ouvre ou se saute, elle n'a pas de
                // suivante.
                onPressed: p.derniere ? null : suivi.suivante,
                child: const Text(
                  'Étape suivante',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
        // Une étape déjà vue ne se saute pas.
        if (!p.vues.contains(p.courante))
          TextButton(
            onPressed: suivi.sauter,
            child: const Text('Sauter cette étape'),
          ),
        const SizedBox(height: TOK_SPACE_SM),
        const Divider(),
        for (final (i, e) in etat.parcours.etapes.indexed)
          RangeeEtape(
            etape: e,
            statut: p.statutDe(i),
            onTap: () => _ouvrir(context, suivi, i),
          ),
        const Divider(),
        TextButton(
          onPressed: () => proposerAbandon(context, ref),
          child: const Text('Abandonner'),
        ),
      ],
    );
  }

  /// Ouvre le récit du pin : l'étape est vue dès l'ouverture, et la suivante
  /// devient courante au retour (FLX-E3).
  Future<void> _ouvrir(
    BuildContext context,
    SuiviParcours suivi,
    int index,
  ) async {
    final avancer = suivi.ouvrir(index);
    await context.pushNamed<void>(
      RouteNames.pin,
      pathParameters: {'slug': etat.parcours.etapes[index].pinSlug},
    );
    if (avancer) suivi.revenirDe(index);
  }
}

/// L'étape courante en relief : son titre, son introduction (R9), et l'accès
/// au récit, jamais automatique (R3).
class _EtapeCourante extends StatelessWidget {
  const _EtapeCourante(this.etape, {required this.onOuvrir});

  final Etape etape;
  final VoidCallback onOuvrir;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onOuvrir,
      child: Padding(
        padding: const EdgeInsets.all(TOK_SPACE_LG),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NumeroEtape(etape.position),
                const SizedBox(width: TOK_SPACE_MD),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(etape.titre, style: TOK_TYPO_DISPLAY_SM),
                      Text(
                        '${etape.categorie} · ${etape.epoque}',
                        style: TOK_TYPO_UI_SM.copyWith(
                          color: TOK_COLOR_TEXTE_SECONDAIRE,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (etape.introduction case final introduction?) ...[
              const SizedBox(height: TOK_SPACE_MD),
              Text(introduction, style: TOK_TYPO_BODY_MD),
            ],
            const SizedBox(height: TOK_SPACE_MD),
            OutlinedButton(
              onPressed: onOuvrir,
              child: const Text('Voir le récit'),
            ),
          ],
        ),
      ),
    ),
  );
}
