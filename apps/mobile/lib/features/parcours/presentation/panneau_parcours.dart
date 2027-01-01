import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/icones/icone.dart';
import '../../../core/router/route_names.dart';
import '../../../core/trace/position_balade.dart';
import '../domain/suivi_parcours.dart';
import 'arret_parcours.dart';
import 'continuer_parcours.dart';
import 'rangee_etape.dart';

/// TOK-DUR-COURT, TOK-DUR-STANDARD et TOK-CRV-EASE-OUT (MOUVEMENT.md).
const _dureeCourte = Duration(milliseconds: 150);
const _dureeStandard = Duration(milliseconds: 250);
const _courbeApparition = Cubic(0, 0, 0.2, 1);

/// Vitesse (points par seconde) au-delà de laquelle un lancer décide seul,
/// comme pour l'aperçu d'un pin.
const _vitesseLancer = 600.0;

/// Part de la hauteur disponible que le panneau peut occuper : on voit
/// toujours un peu de carte.
const _partMaximale = 0.87;

/// Le parcours en cours, posé en bas de la carte (DEC-123,
/// ECR-PARCOURS-EN-COURS-TERRAIN) : l'étape courante et une seule action.
/// Tiré vers le haut, ou au toucher de sa poignée, il montre les étapes et
/// « Arrêter la balade ».
class PanneauParcours extends ConsumerStatefulWidget {
  const PanneauParcours({super.key, this.position});

  /// Où la carte en est : tant qu'elle n'a pas atteint l'étape courante, le
  /// panneau dit où l'on va (DEC-125).
  final ValueListenable<PositionBalade?>? position;

  @override
  ConsumerState<PanneauParcours> createState() => _PanneauParcoursState();
}

class _PanneauParcoursState extends ConsumerState<PanneauParcours>
    with SingleTickerProviderStateMixin {
  /// 0 : replié ; 1 : les étapes sont visibles.
  late final AnimationController _ouverture = AnimationController(
    vsync: this,
    duration: _dureeStandard,
  );
  final _cleEtapes = GlobalKey();

  bool get _deplie => _ouverture.value > 0.5;

  @override
  void dispose() {
    _ouverture.dispose();
    super.dispose();
  }

  void _caler(double cible) {
    final reduit = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _ouverture.animateTo(
      cible,
      duration: reduit ? _dureeCourte : _dureeStandard,
      curve: _courbeApparition,
    );
  }

  void _glisser(DragUpdateDetails d) {
    final hauteur = _cleEtapes.currentContext?.size?.height ?? 0;
    if (hauteur > 0) _ouverture.value -= d.delta.dy / hauteur;
  }

  void _relacher(DragEndDetails d) {
    final vitesse = d.primaryVelocity ?? 0; // positive vers le bas
    if (vitesse.abs() > _vitesseLancer) {
      _caler(vitesse < 0 ? 1 : 0);
    } else {
      _caler(_deplie ? 1 : 0);
    }
  }

  void _lire(EnCours etat) => context.pushNamed<void>(
    RouteNames.pin,
    pathParameters: {'slug': etat.etape.pinSlug},
  );

  Widget _selonPosition(EnCours etat) {
    final etape = _EtapeCourante(etat, onLire: () => _lire(etat));
    final position = widget.position;
    if (position == null) return etape;
    final reduit = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return AnimatedSize(
      duration: reduit ? _dureeCourte : _dureeStandard,
      curve: _courbeApparition,
      alignment: Alignment.topCenter,
      child: ValueListenableBuilder(
        valueListenable: position,
        builder: (context, p, etape) => estArrive(p, etat.progression.courante)
            ? etape!
            : _EnRoute(
                titre: etat.etape.titre,
                part: partVers(p, etat.progression.courante),
              ),
        child: etape,
      ),
    );
  }

  void _choisir(EnCours etat, int index) {
    HapticFeedback.lightImpact(); // TOK-HAP-LEGER
    if (index == etat.progression.courante && etat.progression.couranteLue) {
      return _lire(etat);
    }
    ref.read(suiviParcoursProvider.notifier).aller(index);
    _caler(0);
  }

  @override
  Widget build(BuildContext context) {
    final etat = ref.watch(suiviParcoursProvider);
    if (etat is! EnCours) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, contraintes) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: contraintes.maxHeight.isFinite
              ? contraintes.maxHeight * _partMaximale
              : double.infinity,
        ),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: TOK_COLOR_BLANC_NARRATIF,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(TOK_RADIUS_XXXL),
            ),
            boxShadow: [TOK_SHADOW_MD],
          ),
          child: Material(
            type: MaterialType.transparency,
            child: GestureDetector(
              onVerticalDragUpdate: _glisser,
              onVerticalDragEnd: _relacher,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedBuilder(
                    animation: _ouverture,
                    builder: (context, _) => _Poignee(
                      deplie: _deplie,
                      onTap: () => _caler(_deplie ? 0 : 1),
                    ),
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(
                        TOK_SPACE_LG,
                        0,
                        TOK_SPACE_LG,
                        TOK_SPACE_LG,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _selonPosition(etat),
                          SizeTransition(
                            sizeFactor: _ouverture,
                            alignment: Alignment.topCenter,
                            child: _Etapes(
                              etat,
                              key: _cleEtapes,
                              ouverture: _ouverture,
                              onChoisir: (i) => _choisir(etat, i),
                              onArreter: () => proposerArret(context, ref),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Poignee extends StatelessWidget {
  const _Poignee({required this.deplie, required this.onTap});

  final bool deplie;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    // Un nœud à part : sinon elle se confond avec le panneau, qui se glisse.
    container: true,
    button: true,
    label: deplie ? 'Replier les étapes' : 'Voir les étapes',
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      key: const Key('poignee-parcours'),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: const SizedBox(
        width: double.infinity,
        height: TOK_SPACE_XXL,
        child: Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: TOK_COLOR_TEXTE_TERTIAIRE,
              borderRadius: BorderRadius.all(Radius.circular(TOK_RADIUS_PILL)),
            ),
            child: SizedBox(
              width: TOK_SPACE_XXL + TOK_SPACE_XS,
              height: TOK_SPACE_XS,
            ),
          ),
        ),
      ),
    ),
  );
}

/// L'étape courante : où l'on en est, ce qui attend, et l'action (R2).
class _EtapeCourante extends StatelessWidget {
  const _EtapeCourante(this.etat, {required this.onLire});

  final EnCours etat;
  final VoidCallback onLire;

  @override
  Widget build(BuildContext context) {
    final p = etat.progression;
    final etape = etat.etape;
    final reduit = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Le contenu d'une nouvelle étape entre en fondu ; le bouton, lui, ne
        // bouge pas sous le doigt.
        TweenAnimationBuilder<double>(
          key: ValueKey(etape.pinSlug),
          tween: Tween(begin: 0, end: 1),
          duration: reduit ? _dureeCourte : _dureeStandard,
          curve: _courbeApparition,
          builder: (context, t, enfant) => Opacity(opacity: t, child: enfant),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Semantics(
                      // Annonce « Étape n sur Y » à chaque changement (R14).
                      liveRegion: true,
                      child: Text(
                        'Étape ${p.numero} sur ${p.total}',
                        style: TOK_TYPO_UI_MD.copyWith(
                          color: TOK_COLOR_TEXTE_SECONDAIRE,
                        ),
                      ),
                    ),
                  ),
                  if (p.couranteLue) ...[
                    const SizedBox(width: TOK_SPACE_MD),
                    const IconeApp(
                      Icone.uiCheck,
                      taille: TailleIcone.md,
                      couleur: TOK_COLOR_FONCTIONNEL_SUCCES,
                    ),
                    const SizedBox(width: TOK_SPACE_XS),
                    Text(
                      'Lue',
                      style: TOK_TYPO_UI_MD.copyWith(
                        color: TOK_COLOR_FONCTIONNEL_SUCCES,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: TOK_SPACE_XS),
              Text(etape.titre, style: TOK_TYPO_DISPLAY_LG),
              if (etape.introduction case final introduction?) ...[
                const SizedBox(height: TOK_SPACE_XS),
                Text(
                  introduction,
                  style: TOK_TYPO_BODY_MD.copyWith(
                    color: TOK_COLOR_TEXTE_SECONDAIRE,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: TOK_SPACE_LG),
        if (p.couranteLue)
          BoutonContinuer(etat: etat)
        else
          FilledButton(onPressed: onLire, child: const Text('Lire l’histoire')),
      ],
    );
  }
}

/// Pendant un trajet : où l'on va, et ce qu'il reste à parcourir.
class _EnRoute extends StatelessWidget {
  const _EnRoute({required this.titre, required this.part});

  final String titre;
  final double part;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'En route vers',
        style: TOK_TYPO_UI_MD.copyWith(color: TOK_COLOR_TEXTE_SECONDAIRE),
      ),
      const SizedBox(height: TOK_SPACE_XS),
      Text(titre, style: TOK_TYPO_DISPLAY_LG),
      const SizedBox(height: TOK_SPACE_MD),
      ExcludeSemantics(
        child: LinearProgressIndicator(
          value: part,
          minHeight: TOK_SPACE_XS,
          borderRadius: BorderRadius.circular(TOK_RADIUS_PILL),
        ),
      ),
    ],
  );
}

/// La liste des étapes et l'arrêt, invisibles et muets quand le panneau est
/// replié.
class _Etapes extends StatelessWidget {
  const _Etapes(
    this.etat, {
    super.key,
    required this.ouverture,
    required this.onChoisir,
    required this.onArreter,
  });

  final EnCours etat;
  final Animation<double> ouverture;
  final ValueChanged<int> onChoisir;
  final VoidCallback onArreter;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: ouverture,
    builder: (context, enfant) => ExcludeSemantics(
      excluding: ouverture.value == 0,
      child: ExcludeFocus(excluding: ouverture.value == 0, child: enfant!),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: TOK_SPACE_SM),
        const Divider(),
        for (final (i, e) in etat.parcours.etapes.indexed)
          RangeeEtape(
            etape: e,
            lue: etat.progression.lues.contains(i),
            courante: i == etat.progression.courante,
            suivie: i < etat.parcours.etapes.length - 1,
            onTap: () => onChoisir(i),
          ),
        const Divider(),
        TextButton(
          onPressed: onArreter,
          child: const Text('Arrêter la balade'),
        ),
      ],
    ),
  );
}
