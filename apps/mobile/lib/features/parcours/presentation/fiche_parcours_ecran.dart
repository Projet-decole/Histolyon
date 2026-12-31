import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/carte_dessinee/page_sur_carte.dart';
import '../../../core/router/route_names.dart';
import '../domain/catalogue_parcours.dart';
import '../domain/suivi_parcours.dart';
import 'erreur_parcours.dart';
import 'formats_parcours.dart';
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
      // La carte passe sous la barre d'état : pas de barre de titre.
      body: switch (tous) {
        AsyncData(:final value) => switch (value
            .where((p) => p.slug == slug)
            .firstOrNull) {
          final parcours? => _Fiche(parcours),
          // Un lien vers un parcours qui n'existe plus.
          null => _AvecRetour(
            Text('Ce parcours n’est plus disponible.', style: TOK_TYPO_UI_LG),
          ),
        },
        AsyncError() => _AvecRetour(
          ErreurParcours(
            onReessayer: () => ref.invalidate(catalogueParcoursProvider),
          ),
        ),
        _ => const _AvecRetour(CircularProgressIndicator()),
      },
    );
  }
}

/// Un état sans parcours : le retour reste possible.
class _AvecRetour extends StatelessWidget {
  const _AvecRetour(this.enfant);

  final Widget enfant;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Center(child: enfant),
      const RetourFlottant(),
    ],
  );
}

/// Part de l'écran prise par la carte du parcours.
const _partCarte = 0.32;

class _Fiche extends StatelessWidget {
  const _Fiche(this.parcours);

  final Parcours parcours;

  @override
  Widget build(BuildContext context) => PageSurCarte(
    part: _partCarte,
    ouverture: VignetteTrace(
      parcours: parcours,
      marges: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
    ),
    // Toujours visible, sous le contenu qui défile (R7).
    action: _ActionPrincipale(parcours),
    enfants: [
      Semantics(
        header: true,
        child: Text(parcours.titre, style: TOK_TYPO_DISPLAY_LG),
      ),
      const SizedBox(height: TOK_SPACE_SM),
      LigneMesures(parcours),
      const SizedBox(height: TOK_SPACE_MD),
      _Teaser(parcours.teaser),
      const SizedBox(height: TOK_SPACE_SM),
      _ListeEtapes(parcours.etapes),
    ],
  );
}

/// Lignes du teaser avant « Lire la suite » : les étapes se devinent dessous.
const _lignesTeaser = 4;

/// Le teaser, replié s'il est long pour que les étapes restent en vue.
class _Teaser extends StatefulWidget {
  const _Teaser(this.texte);

  final String texte;

  @override
  State<_Teaser> createState() => _TeaserState();
}

class _TeaserState extends State<_Teaser> {
  bool _entier = false;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, contraintes) {
      final style = DefaultTextStyle.of(context).style.merge(TOK_TYPO_BODY_MD);
      final mesure = TextPainter(
        text: TextSpan(text: widget.texte, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: _lignesTeaser,
      )..layout(maxWidth: contraintes.maxWidth);
      final replie = mesure.didExceedMaxLines && !_entier;
      mesure.dispose();
      final reduit = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      return AnimatedSize(
        duration: reduit ? Duration.zero : _dureeStandard,
        curve: _courbeApparition,
        alignment: Alignment.topCenter,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.texte,
              style: style,
              maxLines: replie ? _lignesTeaser : null,
              overflow: replie ? TextOverflow.ellipsis : null,
              // Le lecteur d'écran lit toujours tout.
              semanticsLabel: widget.texte,
            ),
            if (replie)
              TextButton(
                style: const ButtonStyle(
                  padding: WidgetStatePropertyAll(EdgeInsets.zero),
                  minimumSize: WidgetStatePropertyAll(
                    Size(TOK_SPACE_XXXL, TOK_SPACE_XXXL),
                  ),
                ),
                onPressed: () => setState(() => _entier = true),
                child: const Text('Lire la suite'),
              ),
          ],
        ),
      );
    },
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
            suivie: e != widget.etapes.last,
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
                ? CustomPaint(
                    key: _apercu,
                    painter: e == widget.etapes.last
                        ? null
                        : const LienEtapes.continu(),
                    child: _ApercuEtape(e),
                  )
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
  const _ApercuEtape(this.etape);

  final Etape etape;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(left: retraitEtape, bottom: TOK_SPACE_MD),
    padding: const EdgeInsets.all(TOK_SPACE_LG),
    decoration: BoxDecoration(
      color: TOK_COLOR_FOND_SECONDAIRE,
      borderRadius: BorderRadius.circular(TOK_RADIUS_XXL),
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
