import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/icones/icone.dart';
import '../../../core/navigation/bouton_retour.dart';
import '../../../core/router/route_names.dart';
import '../domain/catalogue_parcours.dart';
import '../domain/suivi_parcours.dart';
import 'erreur_parcours.dart';
import 'formats_parcours.dart';
import 'puce.dart';
import 'rangee_etape.dart';
import 'vignette_trace.dart';

/// TOK-DUR-STANDARD et TOK-CRV-EASE-OUT (MOUVEMENT.md) : l'aperçu d'une étape
/// se déplie dans la fiche.
const _dureeStandard = Duration(milliseconds: 250);
const _courbeApparition = Cubic(0, 0, 0.2, 1);

/// Fiche d'un parcours (CAP-D3.3, ECR-PARCOURS-FICHE-DETAIL), ouverte depuis
/// la liste des parcours.
class FicheParcoursEcran extends ConsumerWidget {
  const FicheParcoursEcran({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tous = ref.watch(catalogueParcoursProvider);
    return Scaffold(
      appBar: AppBar(leading: const BoutonRetour()),
      body: switch (tous) {
        AsyncData(:final value) => switch (value
            .where((p) => p.slug == slug)
            .firstOrNull) {
          final parcours? => _Fiche(parcours),
          // Un lien vers un parcours qui n'existe plus.
          null => Center(
            child: Text(
              'Ce parcours n’est plus disponible.',
              style: TOK_TYPO_UI_LG,
            ),
          ),
        },
        AsyncError() => ErreurParcours(
          onReessayer: () => ref.invalidate(catalogueParcoursProvider),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _Fiche extends StatelessWidget {
  const _Fiche(this.parcours);

  final Parcours parcours;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            TOK_SPACE_LG,
            TOK_SPACE_SM,
            TOK_SPACE_LG,
            TOK_SPACE_XL,
          ),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(TOK_RADIUS_LG),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: VignetteTrace(parcours: parcours),
              ),
            ),
            const SizedBox(height: TOK_SPACE_LG),
            Text(parcours.titre, style: TOK_TYPO_DISPLAY_LG),
            const SizedBox(height: TOK_SPACE_MD),
            Wrap(
              spacing: TOK_SPACE_SM,
              runSpacing: TOK_SPACE_SM,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Puce('Officiel', icone: Icone.uiSucces),
                if (parcours.signature case final signature?)
                  Text(
                    signature,
                    style: TOK_TYPO_UI_MD.copyWith(
                      color: TOK_COLOR_TEXTE_SECONDAIRE,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: TOK_SPACE_LG),
            Text(parcours.teaser, style: TOK_TYPO_BODY_LG),
            const SizedBox(height: TOK_SPACE_XL),
            _Mesures(parcours),
            const SizedBox(height: TOK_SPACE_XL),
            Text('Époques traversées', style: TOK_TYPO_DISPLAY_SM),
            const SizedBox(height: TOK_SPACE_SM),
            Wrap(
              spacing: TOK_SPACE_SM,
              runSpacing: TOK_SPACE_SM,
              children: [for (final e in parcours.epoques) Puce(e)],
            ),
            const SizedBox(height: TOK_SPACE_XL),
            const Divider(),
            _ListeEtapes(parcours.etapes),
          ],
        ),
      ),
      // Toujours visible, sous le contenu qui défile (R7).
      Padding(
        padding: const EdgeInsets.all(TOK_SPACE_LG),
        child: SizedBox(
          width: double.infinity,
          child: _ActionPrincipale(parcours),
        ),
      ),
    ],
  );
}

/// Une seule action, sans choix de mode (R8, DEC-05). Démarrer bascule sur la
/// carte, sans écran intermédiaire (CAP-D3.4 R2).
class _ActionPrincipale extends ConsumerWidget {
  const _ActionPrincipale(this.parcours);

  final Parcours parcours;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final etat = ref.watch(suiviParcoursProvider);
    final fin = ref.watch(derniereFinProvider(parcours.id)).value;
    if (etat is EnCours && etat.parcours.id == parcours.id) {
      return FilledButton(
        onPressed: () => context.goNamed(RouteNames.carte),
        child: const Text('Reprendre'),
      );
    }
    final action = FilledButton(
      onPressed: () {
        ref.read(suiviParcoursProvider.notifier).demarrer(parcours);
        context.goNamed(RouteNames.carte);
      },
      child: Text(
        etat is Abandonne || fin != null
            ? 'Recommencer'
            : 'Démarrer ce parcours',
      ),
    );
    if (fin == null) return action;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Terminé le ${formaterDate(fin.date)} · '
          '${formaterLues(fin.etapesVues, parcours.etapes.length)}',
          textAlign: TextAlign.center,
          style: TOK_TYPO_UI_SM.copyWith(color: TOK_COLOR_TEXTE_SECONDAIRE),
        ),
        const SizedBox(height: TOK_SPACE_SM),
        action,
      ],
    );
  }
}

Future<void> _ouvrirPin(BuildContext context, Etape etape) => context
    .pushNamed<void>(RouteNames.pin, pathParameters: {'slug': etape.pinSlug});

/// Durée, distance, nombre d'étapes et densité (R4). Une mesure que le
/// contenu ne donne pas est absente.
class _Mesures extends StatelessWidget {
  const _Mesures(this.parcours);

  final Parcours parcours;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: TOK_SPACE_XL,
    runSpacing: TOK_SPACE_MD,
    children: [
      if (parcours.dureeMinutes case final minutes?)
        _Mesure(Icone.uiDuree, formaterDuree(minutes), 'Durée estimée'),
      if (parcours.distanceMetres case final metres?)
        _Mesure(Icone.uiDistance, formaterDistance(metres), 'Distance'),
      _Mesure(
        Icone.uiEtapes,
        '${parcours.etapes.length} étapes',
        libelleDensite(parcours.densite),
      ),
    ],
  );
}

class _Mesure extends StatelessWidget {
  const _Mesure(this.icone, this.valeur, this.libelle);

  final Icone icone;
  final String valeur;
  final String libelle;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconeApp(
          icone,
          taille: TailleIcone.md,
          couleur: TOK_COLOR_TEXTE_SECONDAIRE,
        ),
        const SizedBox(width: TOK_SPACE_SM),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(valeur, style: TOK_TYPO_UI_LG),
              Text(
                libelle,
                style: TOK_TYPO_UI_SM.copyWith(
                  color: TOK_COLOR_TEXTE_SECONDAIRE,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Les étapes dans l'ordre ; en toucher une déplie son aperçu dans la fiche,
/// un seul à la fois (R5, R6).
class _ListeEtapes extends StatefulWidget {
  const _ListeEtapes(this.etapes);

  final List<Etape> etapes;

  @override
  State<_ListeEtapes> createState() => _ListeEtapesState();
}

class _ListeEtapesState extends State<_ListeEtapes> {
  int? _depliee;
  final _apercu = GlobalKey();

  /// L'aperçu d'une étape du bas s'ouvre sous le bord : on l'amène à l'écran.
  void _montrerApercu(Duration duree) {
    final contexte = _apercu.currentContext;
    if (contexte == null) return;
    Scrollable.ensureVisible(
      contexte,
      duration: duree,
      curve: _courbeApparition,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduit = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duree = reduit ? Duration.zero : _dureeStandard;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final e in widget.etapes) ...[
          RangeeEtape(
            etape: e,
            deplie: _depliee == e.position,
            onTap: () => setState(
              () => _depliee = _depliee == e.position ? null : e.position,
            ),
          ),
          AnimatedSize(
            duration: duree,
            curve: _courbeApparition,
            alignment: Alignment.topCenter,
            onEnd: () => _montrerApercu(duree),
            child: _depliee == e.position
                ? _ApercuEtape(e, key: _apercu)
                : const SizedBox(width: double.infinity),
          ),
        ],
      ],
    );
  }
}

/// Aperçu d'une étape : son introduction, le teaser du pin, et l'accès au
/// récit. Le titre est déjà dans la rangée, juste au-dessus.
class _ApercuEtape extends StatelessWidget {
  const _ApercuEtape(this.etape, {super.key});

  final Etape etape;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: TOK_SPACE_MD),
    padding: const EdgeInsets.all(TOK_SPACE_LG),
    decoration: BoxDecoration(
      color: TOK_COLOR_FOND_SECONDAIRE,
      borderRadius: BorderRadius.circular(TOK_RADIUS_MD),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (etape.introduction case final introduction?) ...[
          Text(
            introduction,
            style: TOK_TYPO_BODY_MD.copyWith(
              color: TOK_COLOR_TEXTE_SECONDAIRE,
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: TOK_SPACE_SM),
        ],
        Text(etape.teaser, style: TOK_TYPO_BODY_MD),
        const SizedBox(height: TOK_SPACE_MD),
        OutlinedButton(
          onPressed: () => _ouvrirPin(context, etape),
          child: const Text('Lire l’histoire'),
        ),
      ],
    ),
  );
}
