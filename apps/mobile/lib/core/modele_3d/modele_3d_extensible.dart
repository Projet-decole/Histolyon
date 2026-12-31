import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../icones/icone.dart';
import '../navigation/bouton_retour.dart';
import 'au_dessus_de_la_scene.dart';
import 'habillage_3d.dart';
import 'scene_3d.dart';

/// TOK-CRV-SPRING-DOUX (MOUVEMENT.md) : arrivée d'une surface, sans rebond.
const _ressortDoux = SpringDescription(mass: 1, stiffness: 170, damping: 26);

/// Un tour complet du modèle pour un glissé de la largeur du carré.
const _radiansParLargeur = 2 * math.pi;

/// Le modèle 3D d'un pin, dans un carré de la fiche, qui s'agrandit en plein
/// écran (CAP-D8.1, CAP-D8.2, DEC-117).
///
/// Dans le carré, le modèle tourne seul ; un glissé horizontal le fait
/// tourner sous le doigt, un glissé vertical fait défiler la fiche. Le
/// bouton en bas à droite l'agrandit : le même moteur, déjà chargé, quitte
/// le carré pour une couche au-dessus de la page (sa clé globale le déplace
/// sans le recréer) et son cadre s'étend jusqu'à l'écran entier, au ressort
/// doux. Là, il prend tous les gestes (tourner, pincer), et l'habillage
/// apparaît : fermer, titre, crédit, consigne. Fermer, ou le retour du
/// système, le ramène dans son carré.
class Modele3dExtensible extends StatefulWidget {
  const Modele3dExtensible({
    super.key,
    required this.modele,
    required this.titre,
    this.attribution,
    this.sourceRef,
    this.echelle,
    this.web = kIsWeb,
  });

  /// Vrai dans un navigateur ; remplaçable dans un test.
  final bool web;

  final Uri modele;
  final String titre;
  final String? attribution;
  final Uri? sourceRef;
  final String? echelle;

  @override
  State<Modele3dExtensible> createState() => _Modele3dExtensibleState();
}

class _Modele3dExtensibleState extends State<Modele3dExtensible>
    with SingleTickerProviderStateMixin {
  final _cleScene = GlobalKey(debugLabel: 'scene-3d');
  final _cleCarre = GlobalKey(debugLabel: 'carre-3d');
  final _controle = ControleScene3d();
  final _portail = OverlayPortalController();

  /// 0 : dans le carré ; 1 : plein écran.
  late final AnimationController _ouverture = AnimationController.unbounded(
    vsync: this,
  );

  /// Le modèle est dans la couche plein écran (pendant l'animation aussi).
  bool _dehors = false;
  bool _charge = false;
  bool _erreur = false;
  bool _consigneVue = false;
  int _tentative = 0;
  Timer? _minuteurConsigne;

  /// Place du carré dans la couche plein écran, mesurée à chaque ouverture.
  Rect _carre = Rect.zero;

  @override
  void dispose() {
    _minuteurConsigne?.cancel();
    _ouverture.dispose();
    super.dispose();
  }

  bool get _reduit => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  void _surCharge() {
    if (mounted && !_charge) setState(() => _charge = true);
  }

  void _surErreur() {
    if (mounted) setState(() => _erreur = true);
  }

  void _reessayer() => setState(() {
    _erreur = false;
    _charge = false;
    _tentative++;
  });

  /// La place du carré dans la couche où le modèle s'agrandit.
  Rect _mesurerCarre() {
    final carre = _cleCarre.currentContext?.findRenderObject() as RenderBox?;
    final couche = Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (carre == null || couche == null) return Rect.zero;
    return carre.localToGlobal(Offset.zero, ancestor: couche) & carre.size;
  }

  Future<void> _vers(double cible) async {
    if (_reduit) {
      _ouverture.value = cible;
      return;
    }
    await _ouverture.animateWith(
      SpringSimulation(
        _ressortDoux,
        _ouverture.value,
        cible,
        0,
        tolerance: const Tolerance(distance: 0.001, velocity: 0.01),
      ),
    );
    _ouverture.value = cible;
  }

  Future<void> _agrandir() async {
    _carre = _mesurerCarre();
    setState(() {
      _dehors = true;
      _consigneVue = false;
    });
    _portail.show();
    await _vers(1);
    _minuteurConsigne?.cancel();
    _minuteurConsigne = Timer(dureeConsigne3d, _masquerConsigne);
  }

  Future<void> _reduire() async {
    if (!_dehors) return;
    _minuteurConsigne?.cancel();
    _carre = _mesurerCarre();
    await _vers(0);
    if (!mounted) return;
    _portail.hide();
    setState(() => _dehors = false);
  }

  void _masquerConsigne() {
    if (mounted && !_consigneVue) setState(() => _consigneVue = true);
  }

  /// Le moteur 3D, toujours le même : sa clé globale le suit du carré à la
  /// couche plein écran.
  Widget _scene() => KeyedSubtree(
    key: _cleScene,
    child: Scene3d(
      key: ValueKey(_tentative),
      modele: widget.modele,
      description: widget.titre,
      controle: _controle,
      echelle: widget.echelle,
      onCharge: _surCharge,
      onErreur: _surErreur,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final attribution = widget.attribution;
    return PopScope(
      canPop: !_dehors,
      onPopInvokedWithResult: (aQuitte, _) {
        if (!aQuitte) _reduire();
      },
      child: OverlayPortal(
        controller: _portail,
        overlayChildBuilder: _pleinEcran,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              key: const Key('vignette-3d'),
              aspectRatio: 1,
              child: ClipRRect(
                key: _cleCarre,
                borderRadius: BorderRadius.circular(TOK_RADIUS_XXL),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const ColoredBox(color: TOK_COLOR_FOND_SECONDAIRE),
                    if (!_dehors)
                      ExcludeSemantics(child: IgnorePointer(child: _scene())),
                    // Sur le web, la visionneuse est un élément HTML : sans
                    // cette surface, elle prendrait les gestes du carré et le
                    // toucher du bouton (#229).
                    AuDessusDeLaScene(
                      web: widget.web,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (!_dehors) _GesteCarre(controle: _controle),
                          if (!_charge && !_erreur) const _Chargement(),
                          if (_erreur)
                            Center(
                              child: ErreurScene3d(onReessayer: _reessayer),
                            ),
                          Positioned(
                            right: TOK_SPACE_XS,
                            bottom: TOK_SPACE_XS,
                            child: Semantics(
                              button: true,
                              label: 'Voir en 3D : ouvre une reconstitution 3D',
                              excludeSemantics: true,
                              child: IconButton(
                                tooltip: 'Voir en 3D',
                                onPressed: _dehors ? null : _agrandir,
                                icon: const PastilleIcone(
                                  Icone.uiAgrandir,
                                  fond: TOK_COLOR_FOND_PRINCIPAL,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (attribution != null && attribution.isNotEmpty) ...[
              const SizedBox(height: TOK_SPACE_SM),
              Text(
                attribution,
                style: TOK_TYPO_UI_SM.copyWith(
                  color: TOK_COLOR_TEXTE_SECONDAIRE,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// La couche plein écran : le cadre du modèle passe de la place du carré
  /// à l'écran entier, ses coins s'effacent, son fond passe au parchemin ;
  /// l'habillage apparaît sur la fin.
  Widget _pleinEcran(BuildContext context) => AnimatedBuilder(
    animation: _ouverture,
    builder: (context, _) {
      final t = _ouverture.value;
      final ecran = Offset.zero & MediaQuery.sizeOf(context);
      final cadre = Rect.lerp(_carre, ecran, t)!;
      final habillage = ((t - 0.6) / 0.4).clamp(0.0, 1.0);
      return Stack(
        key: const Key('plein-ecran-3d'),
        children: [
          Positioned.fromRect(
            rect: cadre,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(
                lerpDouble(TOK_RADIUS_XXL, 0, t.clamp(0.0, 1.0))!,
              ),
              child: ColoredBox(
                color: Color.lerp(
                  TOK_COLOR_FOND_SECONDAIRE,
                  TOK_COLOR_FOND_PRINCIPAL,
                  t.clamp(0.0, 1.0),
                )!,
                child: Listener(
                  behavior: HitTestBehavior.translucent,
                  onPointerDown: (_) => _masquerConsigne(),
                  child: _scene(),
                ),
              ),
            ),
          ),
          if (habillage > 0) ...[
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Opacity(
                opacity: habillage,
                child: AuDessusDeLaScene(
                  web: widget.web,
                  child: LegendeModele3d(
                    consigne: AnimatedOpacity(
                      opacity: _consigneVue ? 0 : 1,
                      duration: _reduit ? Duration.zero : dureeFondu3d,
                      curve: courbeFondu3d,
                      child: const ConsigneGeste3d(),
                    ),
                    titre: widget.titre,
                    attribution: widget.attribution,
                    sourceRef: widget.sourceRef,
                    onSource: (source) => ouvrirSourceModele(context, source),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(TOK_SPACE_XS),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Opacity(
                    opacity: habillage,
                    child: AuDessusDeLaScene(
                      web: widget.web,
                      child: IconButton(
                        tooltip: 'Fermer la vue 3D',
                        onPressed: _reduire,
                        icon: const PastilleIcone(Icone.uiFermeture),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      );
    },
  );
}

/// Les gestes du modèle dans le carré : seul le glissé horizontal le fait
/// tourner, le glissé vertical reste à la fiche qui défile.
class _GesteCarre extends StatelessWidget {
  const _GesteCarre({required this.controle});

  final ControleScene3d controle;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, contraintes) {
      final largeur = math.max(contraintes.maxWidth, 1);
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragUpdate: (d) =>
            controle.tourner(d.delta.dx / largeur * _radiansParLargeur),
        onHorizontalDragEnd: (d) => controle.relacher(
          (d.primaryVelocity ?? 0) / largeur * _radiansParLargeur,
        ),
      );
    },
  );
}

/// Chargement discret, au centre (ECR-PIN-CONSULTATION-3D).
class _Chargement extends StatelessWidget {
  const _Chargement();

  @override
  Widget build(BuildContext context) => Center(
    child: IgnorePointer(
      child: Text(
        'Chargement de la reconstitution…',
        style: TOK_TYPO_UI_SM.copyWith(color: TOK_COLOR_TEXTE_SECONDAIRE),
      ),
    ),
  );
}
