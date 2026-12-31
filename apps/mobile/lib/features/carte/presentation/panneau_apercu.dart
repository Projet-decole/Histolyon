import 'dart:ui' show lerpDouble;

import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../../../core/carte_dessinee/carte_dessinee.dart';
import '../../../core/carte_dessinee/lieu_en_ouverture.dart';
import '../../../core/carte_dessinee/page_sur_carte.dart';
import '../../../core/icones/icone.dart';
import '../../../core/navigation/bouton_retour.dart';

import '../domain/pins_visibles.dart';
import 'apercu_pin.dart';
import 'au_dessus_de_la_carte.dart';
import 'mesure.dart';
import 'mouvement.dart';

/// Vitesse (points par seconde) au-delà de laquelle un lancer décide seul.
const _vitesseLancer = 600.0;

/// Position du panneau : -1 caché sous l'écran, 0 aperçu, 1 déplié.
const _cache = -1.0;
const _apercu = 0.0;
const _deplie = 1.0;

/// Le panneau de l'aperçu (CAP-D2.4), posé en bas de la carte comme une
/// feuille iOS à deux hauteurs (`sheets.md`) : il monte au ressort doux
/// (TOK-CRV-SPRING-DOUX) quand un pin devient courant, suit le doigt
/// (TOK-DUR-CONTINU), se cale sur la hauteur la plus proche en tenant compte
/// de la vitesse, se ferme tiré vers le bas, et tiré jusqu'en haut passe à la
/// vue développée ([onDeplier]).
///
/// Le dépliement est une transition partagée (« smart animate ») : le titre
/// et la catégorie glissent de leur place dans l'aperçu vers leur place exacte
/// dans la fiche, le titre passe de TOK-TYPO-DISPLAY-MD à DISPLAY-LG, la
/// flèche de retour apparaît, la feuille perd ses coins et prend le
/// parchemin. Déplié, le panneau est l'en-tête de la fiche : la fiche se pose
/// dessus et seul le récit apparaît. Au retour, le mouvement se rejoue à
/// l'envers.
class PanneauApercu extends StatefulWidget {
  const PanneauApercu({
    super.key,
    required this.pin,
    required this.onFermer,
    required this.onDeplier,
    this.mention,
  });

  /// Pin courant, ou `null` : le panneau descend puis disparaît.
  final PinCarte? pin;

  /// Mention discrète sous le titre (CAP-D2.4 R7), ou aucune.
  final String? mention;

  /// Le geste demande la fermeture : la carte oublie le pin courant.
  final VoidCallback onFermer;

  /// Le panneau est déplié : ouvrir la consultation de ce pin. Le futur se
  /// termine au retour, et le panneau redescend alors à l'aperçu.
  final Future<void> Function(PinCarte pin) onDeplier;

  @override
  State<PanneauApercu> createState() => _PanneauApercuState();
}

class _PanneauApercuState extends State<PanneauApercu>
    with SingleTickerProviderStateMixin {
  late final AnimationController _position = AnimationController.unbounded(
    vsync: this,
    value: _cache,
  );

  /// Pin affiché : reste le dernier pendant la descente de fermeture.
  PinCarte? _affiche;

  /// Hauteur naturelle de l'aperçu (poignée comprise), mesurée.
  double _hauteurApercu = 0;

  /// Hauteur disponible au-dessus de la barre de navigation.
  double _hauteurMax = 0;

  /// Repères du titre et de la catégorie dans l'aperçu, et leur place mesurée
  /// (depuis le haut de la feuille), pour le dépliement partagé.
  final _cleContenu = GlobalKey();
  final _cleLigne = GlobalKey();
  final _cleTitre = GlobalKey();
  double _yLigne = 0;
  double _yTitre = 0;

  void _mesurerEnTete() {
    final contenu = _cleContenu.currentContext?.findRenderObject();
    double? y(GlobalKey cle) {
      final rendu = cle.currentContext?.findRenderObject();
      if (rendu is! RenderBox || contenu is! RenderBox) return null;
      return rendu.localToGlobal(Offset.zero, ancestor: contenu).dy;
    }

    _yLigne = y(_cleLigne) ?? _yLigne;
    _yTitre = y(_cleTitre) ?? _yTitre;
  }

  @override
  void initState() {
    super.initState();
    if (widget.pin != null) _ouvrir(widget.pin!);
  }

  @override
  void didUpdateWidget(PanneauApercu ancien) {
    super.didUpdateWidget(ancien);
    final pin = widget.pin;
    if (pin == null && _affiche != null) {
      _descendre();
    } else if (pin != null && pin.slug != _affiche?.slug) {
      if (_affiche == null || _position.value <= _cache + 0.01) {
        _ouvrir(pin);
      } else {
        // R6 : l'aperçu reste ouvert, son contenu change en fondu.
        setState(() => _affiche = pin);
        if (_position.value != _apercu) _caler(_apercu);
      }
    }
  }

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  void _ouvrir(PinCarte pin) {
    _affiche = pin;
    _position.value = _cache;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _caler(_apercu);
    });
  }

  Future<void> _descendre() async {
    await _position.animateTo(
      _cache,
      duration: dureeAdaptee(context, dureeStandard),
      curve: courbeDisparition,
    );
    if (mounted && widget.pin == null) setState(() => _affiche = null);
  }

  /// Amène le panneau à [cible], au ressort doux, en partant de la vitesse
  /// du geste ([vitesse], en positions par seconde).
  Future<void> _caler(double cible, {double vitesse = 0}) async {
    if (cible == _deplie) {
      // Vers la fiche : une montée courte et réglée, pas un ressort, dont la
      // fin s'étire avant de s'immobiliser et retardait le récit (#204).
      await _position.animateTo(
        _deplie,
        duration: dureeAdaptee(context, dureeStandard),
        curve: courbeApparition,
      );
    } else if (mouvementReduit(context)) {
      await _position.animateTo(
        cible,
        duration: dureeCourte,
        curve: courbeApparition,
      );
    } else {
      await _position.animateWith(
        SpringSimulation(ressortDoux, _position.value, cible, vitesse),
      );
    }
    if (!mounted) return;
    // Le ressort s'arrête à une tolérance près : on pose la valeur exacte.
    _position.value = cible;
    final pin = _affiche;
    if (cible == _cache) {
      widget.onFermer();
    } else if (cible == _deplie && pin != null) {
      // Déplié, le panneau reste l'en-tête de la fiche jusqu'au retour, puis
      // le mouvement se rejoue à l'envers.
      await widget.onDeplier(pin);
      if (mounted && widget.pin != null) _caler(_apercu);
    }
  }

  void _deplier() {
    _mesurerEnTete();
    _caler(_deplie);
  }

  /// Points de geste pour une unité de position, vers le haut ou le bas.
  double get _courseHaut =>
      (_hauteurMax - _hauteurApercu).clamp(1, double.infinity);
  double get _courseBas => _hauteurApercu.clamp(1, double.infinity);

  void _glisser(DragUpdateDetails maj) {
    if (_position.value.abs() < 0.01) _mesurerEnTete();
    _position.stop();
    final v = _position.value;
    final course = (v > _apercu || maj.delta.dy < 0) ? _courseHaut : _courseBas;
    _position.value = (v - maj.delta.dy / course).clamp(_cache, _deplie);
  }

  void _relacher(DragEndDetails fin) {
    final vy = fin.primaryVelocity ?? 0; // positif vers le bas
    final v = _position.value;
    final vitesse = -vy / (vy < 0 ? _courseHaut : _courseBas);
    final double cible;
    if (vy > _vitesseLancer) {
      cible = v > _apercu ? _apercu : _cache;
    } else if (vy < -_vitesseLancer) {
      cible = _deplie;
    } else if (v > 0.5) {
      cible = _deplie;
    } else if (v < -0.4) {
      cible = _cache;
    } else {
      cible = _apercu;
    }
    _caler(cible, vitesse: vitesse);
  }

  @override
  Widget build(BuildContext context) {
    final pin = _affiche;
    if (pin == null) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, contraintes) {
        _hauteurMax = contraintes.maxHeight;
        return AnimatedBuilder(
          animation: _position,
          builder: (context, _) {
            final v = _position.value;
            final ouvert = v.clamp(0.0, 1.0);
            final hauteur = v >= 0
                ? lerpDouble(_hauteurApercu, _hauteurMax, ouvert)!
                : _hauteurApercu;
            // Caché : sous le bord de l'écran, attribution comprise.
            final descente = v < 0
                ? -v * (_hauteurApercu + TOK_SPACE_XXL)
                : 0.0;
            // COMP-BACKDROP : la carte se voile derrière l'aperçu (encre
            // brune, TOK-OPACITY-BACKDROP-M6), comme sur la maquette. Le
            // voile ne capte pas le toucher : un autre pin reste touchable
            // (CAP-D2.4 R6), et toucher la carte ferme l'aperçu.
            final presence = (v - _cache).clamp(0.0, 1.0);
            return Stack(
              fit: StackFit.expand,
              children: [
                IgnorePointer(
                  child: ColoredBox(
                    key: const Key('voile-apercu'),
                    color: TOK_COLOR_TEXTE_PRINCIPAL.withValues(
                      alpha: TOK_OPACITY_BACKDROP_M6 * presence,
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Transform.translate(
                    offset: Offset(0, descente),
                    // Sur le web, la carte ne reçoit pas les gestes faits
                    // sur la feuille (#230).
                    child: AuDessusDeLaCarte(
                      child: GestureDetector(
                        onVerticalDragUpdate: _glisser,
                        onVerticalDragEnd: _relacher,
                        child: Semantics(
                          onDismiss: widget.onFermer,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // CF4 de CAP-D1.1 : attribution visible au-dessus
                              // de l'aperçu ; elle s'efface quand il se déplie.
                              ClipRect(
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  heightFactor: 1 - ouvert,
                                  child: Opacity(
                                    opacity: (1 - ouvert * 3).clamp(0, 1),
                                    child: const MentionAttribution(),
                                  ),
                                ),
                              ),
                              _Feuille(
                                hauteur: hauteur,
                                ouvert: ouvert,
                                enTete: ouvert > 0
                                    ? _EnTetePartage(
                                        pin: pin,
                                        ouvert: ouvert,
                                        yLigne: _yLigne,
                                        yTitre: _yTitre,
                                      )
                                    : null,
                                child: Mesure(
                                  onTaille: (t) {
                                    if ((t.height - _hauteurApercu).abs() >
                                        0.5) {
                                      setState(() => _hauteurApercu = t.height);
                                    }
                                  },
                                  child: TweenAnimationBuilder<double>(
                                    // R6 : le contenu d'un nouveau pin entre en
                                    // fondu, sans refermer l'aperçu.
                                    key: ValueKey(pin.slug),
                                    tween: Tween(begin: 0, end: 1),
                                    duration: dureeAdaptee(
                                      context,
                                      dureeCourte,
                                    ),
                                    curve: courbeApparition,
                                    builder: (context, opacite, enfant) =>
                                        Opacity(
                                          opacity: opacite,
                                          child: enfant,
                                        ),
                                    child: ApercuPin(
                                      key: _cleContenu,
                                      pin: pin,
                                      mention: widget.mention,
                                      depliement: ouvert,
                                      cleLigne: _cleLigne,
                                      cleTitre: _cleTitre,
                                      onPoignee: _deplier,
                                      onVoirRecit: _deplier,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

/// La feuille : blanc narratif aux coins arrondis en aperçu, parchemin
/// plein cadre une fois dépliée (le fond de la consultation).
class _Feuille extends StatelessWidget {
  const _Feuille({
    required this.hauteur,
    required this.ouvert,
    required this.child,
    this.enTete,
  });

  final double hauteur;
  final double ouvert;
  final Widget child;

  /// En-tête partagé, dessiné par-dessus pendant le dépliement.
  final Widget? enTete;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: hauteur,
    width: double.infinity,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: Color.lerp(
          TOK_COLOR_BLANC_NARRATIF,
          TOK_COLOR_FOND_PRINCIPAL,
          ouvert,
        ),
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(lerpDouble(TOK_RADIUS_XXXL, 0, ouvert)!),
        ),
        boxShadow: const [TOK_SHADOW_MD],
      ),
      child: ClipRect(
        child: Stack(
          children: [
            OverflowBox(
              alignment: Alignment.topCenter,
              minHeight: 0,
              maxHeight: double.infinity,
              child: child,
            ),
            ?enTete,
          ],
        ),
      ),
    ),
  );
}

/// Le titre, la catégorie et la flèche de retour pendant le dépliement : ils
/// partent de leur place dans l'aperçu ([yTitre], [yLigne]) et arrivent à
/// leur place exacte dans la fiche (sous la barre d'application, titre puis
/// catégorie, comme `PinEcran`).
class _EnTetePartage extends StatelessWidget {
  const _EnTetePartage({
    required this.pin,
    required this.ouvert,
    required this.yLigne,
    required this.yTitre,
  });

  final PinCarte pin;
  final double ouvert;
  final double yLigne;
  final double yTitre;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, contraintes) {
      final haut = MediaQuery.paddingOf(context).top;
      final largeur = contraintes.maxWidth - 2 * TOK_SPACE_LG;
      // Dans la fiche : l'image d'ouverture, puis le titre.
      final hauteurImage = hauteurOuverture(context, partOuvertureRecit);
      final titreFiche = hauteurImage;
      final hauteurTitreFiche = (TextPainter(
        text: TextSpan(text: pin.titre, style: TOK_TYPO_DISPLAY_LG),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
      )..layout(maxWidth: largeur)).height;
      final ligneFiche = titreFiche + hauteurTitreFiche + TOK_SPACE_SM;
      final t = ouvert;
      return Stack(
        children: [
          // L'image d'ouverture de la fiche paraît sur la fin du geste, déjà à
          // sa place : la fiche se pose dessus sans que rien ne saute.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: hauteurImage,
            child: IgnorePointer(
              child: Opacity(
                opacity: ((t - 0.6) / 0.4).clamp(0, 1),
                child: SousLaFeuille(
                  LieuEnOuverture(
                    titre: pin.titre,
                    lieu: (lat: pin.lat, lon: pin.lon),
                    categorieSlug: pin.categorieSlug,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: lerpDouble(yTitre, titreFiche, t),
            left: TOK_SPACE_LG,
            right: TOK_SPACE_LG,
            child: Text(
              pin.titre,
              style: TextStyle.lerp(
                TOK_TYPO_DISPLAY_MD,
                TOK_TYPO_DISPLAY_LG,
                t,
              ),
            ),
          ),
          Positioned(
            top: lerpDouble(yLigne, ligneFiche, t),
            left: TOK_SPACE_LG,
            right: TOK_SPACE_LG,
            child: LignePin(pin: pin),
          ),
          // La flèche de retour de la fiche apparaît sur le dernier quart du
          // geste, quand la feuille a presque atteint le haut : plus tôt,
          // elle chevaucherait le titre qui monte.
          Positioned(
            top: haut + TOK_SPACE_SM,
            left: TOK_SPACE_MD,
            child: IgnorePointer(
              child: Opacity(
                opacity: ((t - 0.75) * 4).clamp(0, 1),
                child: const PastilleIcone.posee(Icone.uiRetour),
              ),
            ),
          ),
        ],
      );
    },
  );
}
