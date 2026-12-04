import 'dart:math' as math;

import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/session/session_providers.dart';
import '../domain/frise_epoques.dart';

/// TOK-DUR-STANDARD (MOUVEMENT.md) : calage d'une poignée, fondu du titre.
const _dureeStandard = Duration(milliseconds: 250);

/// TOK-DUR-COURT : réaction d'une poignée qu'on saisit.
const _dureeCourte = Duration(milliseconds: 150);

/// Poignée de la maquette (ECR-CARTE-PRINCIPALE--nominal_charge) : 24 pt à
/// l'œil, cerclage blanc de 3 pt ; zone de prise de 48 dp (cible tactile
/// minimale, `apple-design` › accessibility).
const _diametrePoignee = TOK_SPACE_XL;
const _cerclage = TOK_SPACE_XS * 3 / 4;
const _zonePrise = TOK_SPACE_XXXL;
const _epaisseurRail = TOK_SPACE_XS;
const _hauteurGraduation = TOK_SPACE_MD;
const _largeurGraduation = TOK_SPACE_XS / 3;

/// Slider d'époques en plage (CAP-D1.2, COMP-SLIDER-EPOQUE, DEC-112).
///
/// Une carte flottante au-dessus du fond de carte : titre de la période en
/// haut à gauche, rail gradué d'une marque par époque, deux poignées libres,
/// puis les dates et les époques de la plage, qui suivent les poignées.
///
/// Les deux poignées sont libres : la plage va de la plus à gauche à la plus
/// à droite, si bien qu'une poignée peut passer par-dessus l'autre et que les
/// rôles « depuis » et « jusqu'à » s'échangent d'eux-mêmes. Pendant le geste,
/// la poignée suit le doigt et seule la plage affichée change ; à la
/// relâche, elle se cale sur l'époque la plus proche et la plage partagée est
/// mise à jour (les pins ne se rechargent qu'à ce moment, R7). Le zoom de la
/// frise (R12, R13) viendra avec #187.
class SliderEpoques extends ConsumerStatefulWidget {
  const SliderEpoques({super.key, required this.frise});

  final FriseEpoques frise;

  @override
  ConsumerState<SliderEpoques> createState() => _SliderEpoquesState();
}

class _SliderEpoquesState extends ConsumerState<SliderEpoques>
    with SingleTickerProviderStateMixin {
  /// Position de chaque poignée, en époques (0 = la première). Pas ordonnées :
  /// une poignée peut passer devant l'autre.
  final _positions = <double>[0, 0];

  /// Poignée tenue par le doigt, `null` au repos.
  int? _tenue;

  /// Écart entre le centre de la poignée tenue et le doigt, gardé pendant le
  /// geste pour que la poignée ne saute pas sous le doigt.
  double _ecart = 0;

  /// Calage animé à la relâche : positions de départ et d'arrivée.
  late final AnimationController _calage = AnimationController(
    vsync: this,
    duration: _dureeStandard,
  )..addListener(_suivreCalage);
  List<double> _depart = [0, 0];
  List<double> _arrivee = [0, 0];

  /// Dernier titre affiché, gardé pendant qu'il s'estompe.
  String? _dernierTitre;

  FriseEpoques get _frise => widget.frise;

  @override
  void dispose() {
    _calage.dispose();
    super.dispose();
  }

  /// Aligne les poignées sur la plage partagée quand elle change ailleurs
  /// (lancement, parcours), sans toucher à un geste ou un calage en cours.
  void _synchroniser(PlageEpoques? plage) {
    if (_tenue != null || _calage.isAnimating) return;
    final i = _frise.indices(plage);
    final bas = math.min(_positions[0], _positions[1]);
    final haut = math.max(_positions[0], _positions[1]);
    if (bas == i.depuis && haut == i.jusqua) return;
    _positions
      ..[0] = i.depuis.toDouble()
      ..[1] = i.jusqua.toDouble();
  }

  void _suivreCalage() {
    final t = Curves.easeOut.transform(_calage.value);
    setState(() {
      for (var k = 0; k < 2; k++) {
        _positions[k] = _depart[k] + (_arrivee[k] - _depart[k]) * t;
      }
    });
  }

  void _caler() {
    _depart = [..._positions];
    _arrivee = [for (final p in _positions) _frise.caler(p).toDouble()];
    final bas = math.min(_arrivee[0], _arrivee[1]).toInt();
    final haut = math.max(_arrivee[0], _arrivee[1]).toInt();
    ref
        .read(plageEpoquesSelectionProvider.notifier)
        .definir(_frise.plage(bas, haut));
    HapticFeedback.mediumImpact(); // TOK-HAP-FRANC
    _calage.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    _synchroniser(ref.watch(plageEpoquesSelectionProvider));
    final depuis = _frise.caler(math.min(_positions[0], _positions[1]));
    final jusqua = _frise.caler(math.max(_positions[0], _positions[1]));
    final periode = _frise.periodeDe(depuis, jusqua);
    if (periode != null) _dernierTitre = periode.libelle;

    return Container(
      margin: const EdgeInsets.all(TOK_SPACE_LG),
      padding: const EdgeInsets.fromLTRB(
        TOK_SPACE_LG,
        TOK_SPACE_MD,
        TOK_SPACE_LG,
        TOK_SPACE_MD,
      ),
      decoration: BoxDecoration(
        color: TOK_COLOR_BLANC_NARRATIF,
        borderRadius: BorderRadius.circular(TOK_RADIUS_LG),
        boxShadow: const [TOK_SHADOW_MD],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AnimatedOpacity(
            opacity: periode == null ? 0 : 1,
            duration: _dureeStandard,
            child: Text(
              _dernierTitre ?? '',
              key: const Key('titre-periode'),
              style: TOK_TYPO_DISPLAY_SM.copyWith(
                color: TOK_COLOR_TEXTE_PRINCIPAL,
              ),
            ),
          ),
          LayoutBuilder(
            builder: (context, contraintes) =>
                _rail(contraintes.maxWidth, depuis, jusqua),
          ),
        ],
      ),
    );
  }

  /// Le rail, les poignées et l'étiquette des dates, à la largeur donnée.
  Widget _rail(double largeur, int depuis, int jusqua) {
    final geo = _Geometrie(largeur, _frise.dernier);
    final bas = math.min(_positions[0], _positions[1]);
    final haut = math.max(_positions[0], _positions[1]);
    // La poignée la plus à gauche annonce le début, l'autre la fin.
    final debut = _positions[0] <= _positions[1] ? 0 : 1;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          // Le geste part du point où le doigt s'est posé, pas de celui où
          // le glissé est reconnu : la poignée ne saute pas.
          dragStartBehavior: DragStartBehavior.down,
          onHorizontalDragStart: (d) {
            _calage.stop();
            final tenue = _plusProche(geo.position(d.localPosition.dx));
            setState(() {
              _tenue = tenue;
              _ecart = geo.x(_positions[tenue]) - d.localPosition.dx;
            });
          },
          onHorizontalDragUpdate: (d) {
            final tenue = _tenue;
            if (tenue == null) return;
            setState(
              () =>
                  _positions[tenue] = geo.position(d.localPosition.dx + _ecart),
            );
          },
          onHorizontalDragEnd: (_) {
            setState(() => _tenue = null);
            _caler();
          },
          onTapUp: (d) {
            final p = geo.position(d.localPosition.dx);
            _positions[_plusProche(p)] = p;
            _caler();
          },
          child: SizedBox(
            height: _zonePrise,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _Rail(geo: geo, bas: bas, haut: haut),
                  ),
                ),
                for (var k = 0; k < 2; k++)
                  Positioned(
                    left: geo.x(_positions[k]) - _zonePrise / 2,
                    top: 0,
                    width: _zonePrise,
                    height: _zonePrise,
                    child: Semantics(
                      container: true,
                      slider: true,
                      label: k == debut
                          ? 'Début de la plage : '
                                '${_frise.epoques[depuis].libelle}'
                          : 'Fin de la plage : '
                                '${_frise.epoques[jusqua].libelle}',
                      excludeSemantics: true,
                      child: _Poignee(
                        key: Key('poignee-$k'),
                        tenue: _tenue == k,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        CustomSingleChildLayout(
          delegate: _CentreSur(geo.x((bas + haut) / 2)),
          child: Column(
            key: const Key('dates-plage'),
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _datesPlage(_frise, depuis, jusqua),
                style: TOK_TYPO_UI_MD.copyWith(
                  color: TOK_COLOR_TEXTE_SECONDAIRE,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                _libellePlage(_frise, depuis, jusqua),
                style: TOK_TYPO_UI_SM.copyWith(
                  color: TOK_COLOR_TEXTE_TERTIAIRE,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// La poignée la plus proche de [position] ; à égalité (poignées
  /// superposées), celle de fin, que le geste pourra ramener à gauche.
  int _plusProche(double position) =>
      (_positions[0] - position).abs() < (_positions[1] - position).abs()
      ? 0
      : 1;
}

/// Correspondance entre une position (en époques) et un abscisse : le rail
/// s'arrête à une demi-zone de prise des bords, pour que les poignées des
/// extrémités restent entièrement saisissables.
class _Geometrie {
  _Geometrie(this.largeur, this.dernier);

  final double largeur;
  final int dernier;

  double get _debut => _zonePrise / 2;
  double get _longueur => math.max(largeur - _zonePrise, 0);
  double get pas => dernier == 0 ? 0 : _longueur / dernier;

  double x(double position) => _debut + position * pas;

  double position(double x) =>
      pas == 0 ? 0 : ((x - _debut) / pas).clamp(0, dernier).toDouble();
}

/// Rail sable, plage en orange, une marque verticale par époque.
class _Rail extends CustomPainter {
  _Rail({required this.geo, required this.bas, required this.haut});

  final _Geometrie geo;
  final double bas;
  final double haut;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final rayon = const Radius.circular(_epaisseurRail / 2);
    canvas.drawRRect(
      RRect.fromLTRBR(
        geo.x(0),
        y - _epaisseurRail / 2,
        geo.x(geo.dernier.toDouble()),
        y + _epaisseurRail / 2,
        rayon,
      ),
      Paint()..color = TOK_COLOR_FOND_TERTIAIRE,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(
        geo.x(bas),
        y - _epaisseurRail / 2,
        geo.x(haut),
        y + _epaisseurRail / 2,
        rayon,
      ),
      Paint()..color = TOK_COLOR_PRIMARY_CLAIR,
    );
    for (var i = 0; i <= geo.dernier; i++) {
      final dansLaPlage = i >= bas - 0.001 && i <= haut + 0.001;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(geo.x(i.toDouble()), y),
            width: _largeurGraduation,
            height: _hauteurGraduation,
          ),
          const Radius.circular(_largeurGraduation / 2),
        ),
        Paint()
          ..color = dansLaPlage
              ? TOK_COLOR_PRIMARY_CLAIR
              : TOK_COLOR_FOND_TERTIAIRE,
      );
    }
  }

  @override
  bool shouldRepaint(_Rail ancien) =>
      ancien.bas != bas || ancien.haut != haut || ancien.geo.pas != geo.pas;
}

/// Poignée orange cerclée de blanc, détachée du fond par une ombre ; elle
/// grossit légèrement quand on la tient (retour immédiat, sans halo).
class _Poignee extends StatelessWidget {
  const _Poignee({super.key, required this.tenue});

  final bool tenue;

  @override
  Widget build(BuildContext context) => Center(
    child: AnimatedScale(
      scale: tenue ? 1.15 : 1,
      duration: _dureeCourte,
      curve: Curves.easeOut,
      child: Container(
        width: _diametrePoignee,
        height: _diametrePoignee,
        decoration: BoxDecoration(
          color: TOK_COLOR_PRIMARY_CLAIR,
          shape: BoxShape.circle,
          border: Border.all(color: TOK_COLOR_BLANC_NARRATIF, width: _cerclage),
          boxShadow: [tenue ? TOK_SHADOW_LG : TOK_SHADOW_MD],
        ),
      ),
    ),
  );
}

/// Centre l'enfant sur l'abscisse donnée, sans le laisser déborder.
class _CentreSur extends SingleChildLayoutDelegate {
  _CentreSur(this.centre);

  final double centre;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints contraintes) =>
      contraintes.loosen();

  @override
  Size getSize(BoxConstraints contraintes) => Size(
    contraintes.maxWidth,
    TOK_TYPO_UI_MD.fontSize! * TOK_TYPO_UI_MD.height! +
        TOK_TYPO_UI_SM.fontSize! * TOK_TYPO_UI_SM.height!,
  );

  @override
  Offset getPositionForChild(Size taille, Size enfant) => Offset(
    (centre - enfant.width / 2).clamp(
      0,
      math.max(taille.width - enfant.width, 0),
    ),
    0,
  );

  @override
  bool shouldRelayout(_CentreSur ancien) => ancien.centre != centre;
}

String _libellePlage(FriseEpoques frise, int depuis, int jusqua) {
  final debut = frise.epoques[depuis].libelle;
  if (depuis == jusqua) return debut;
  return '$debut – ${frise.epoques[jusqua].libelle}';
}

/// « 476 – 1492 », « 680 av. J.-C. – 476 » (années négatives = avant J.-C.).
String _datesPlage(FriseEpoques frise, int depuis, int jusqua) =>
    '${_annee(frise.epoques[depuis].borneDebut)} – '
    '${_annee(frise.epoques[jusqua].borneFin)}';

String _annee(int annee) => annee < 0 ? '${-annee} av. J.-C.' : '$annee';
