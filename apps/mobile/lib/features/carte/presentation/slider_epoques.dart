import 'dart:math' as math;

import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/session/session_providers.dart';
import '../domain/frise_epoques.dart';

/// TOK-DUR-STANDARD (MOUVEMENT.md) : calage d'une poignée, fondu du titre.
const _dureeStandard = Duration(milliseconds: 250);

/// TOK-DUR-LONG : recadrage de la frise visible à la relâche (R12).
const _dureeLongue = Duration(milliseconds: 400);

/// TOK-DUR-COURT : réaction d'une poignée qu'on saisit.
const _dureeCourte = Duration(milliseconds: 150);

/// Vitesse d'élargissement de la frise quand une poignée est tenue au bord,
/// en époques par seconde, au plus profond du bord (CAP-D1.2 R13, DEC-118).
const _vitesseElargissement = 6.0;

/// Vitesse du doigt à la relâche (points par seconde) au-delà de laquelle la
/// poignée part sur sa lancée (R15) : le seuil du panneau de l'aperçu.
const _vitesseLancer = 600.0;

/// Distance parcourue sur sa lancée par seconde de vitesse au lâcher : la
/// décélération normale du défilement iOS (0,998 par milliseconde), soit
/// `0,998 / (1 - 0,998) / 1000` (« Designing Fluid Interfaces », WWDC 2018).
const _elanParVitesse = 0.998 / (1 - 0.998) / 1000;

/// Lancée vers l'intérieur de la plage, vers l'autre poignée, la poignée n'a
/// que très peu d'élan : la décélération rapide d'iOS (0,99 par
/// milliseconde), dix fois moins de distance (DEC-118).
const _elanInterieurParVitesse = 0.99 / (1 - 0.99) / 1000;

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
/// haut à gauche, noms des époques ou des périodes, rail gradué d'une marque
/// par époque, deux poignées libres, puis les dates et les époques de la
/// plage, qui suivent les poignées.
///
/// Les deux poignées sont libres : la plage va de la plus à gauche à la plus
/// à droite, si bien qu'une poignée peut passer par-dessus l'autre et que les
/// rôles « depuis » et « jusqu'à » s'échangent d'eux-mêmes. Pendant le geste,
/// la poignée suit le doigt et seule la plage affichée change ; à la
/// relâche, elle se cale sur l'époque la plus proche et la plage partagée est
/// mise à jour (les pins ne se rechargent qu'à ce moment, R7).
///
/// Zoom (R12, R13, DEC-118) : seule une partie de la frise est visible,
/// cadrée au repos sur la plage avec une époque de marge. Une poignée tenue
/// dans la bande de bord de cette partie (avant le bout du rail, pour que le
/// doigt ait de la place) élargit la frise de ce côté, l'autre bord restant
/// fixe, d'autant plus vite qu'elle s'enfonce ; à la relâche, la frise se
/// recadre en douceur. Lancée (R15), la poignée part sur sa lancée, comme
/// une liste iOS, et la frise se recadre sur la nouvelle plage.
class SliderEpoques extends ConsumerStatefulWidget {
  const SliderEpoques({super.key, required this.frise});

  final FriseEpoques frise;

  @override
  ConsumerState<SliderEpoques> createState() => _SliderEpoquesState();
}

class _SliderEpoquesState extends ConsumerState<SliderEpoques>
    with TickerProviderStateMixin {
  /// Position de chaque poignée, en époques (0 = la première). Pas ordonnées :
  /// une poignée peut passer devant l'autre.
  final _positions = <double>[0, 0];

  /// Partie visible de la frise, `null` avant la première synchronisation.
  FenetreFrise? _fenetre;

  /// Poignée tenue par le doigt, `null` au repos.
  int? _tenue;

  /// Écart entre le centre de la poignée tenue et le doigt, gardé pendant le
  /// geste pour que la poignée ne saute pas sous le doigt.
  double _ecart = 0;

  /// Dernière abscisse du doigt (écart compris), relue à chaque pas de
  /// l'élargissement.
  double _doigt = 0;

  /// Largeur du rail, connue au dernier rendu.
  double _largeur = 0;

  /// Calage animé à la relâche : positions et fenêtre de départ et d'arrivée.
  late final AnimationController _calage = AnimationController(
    vsync: this,
    duration: _dureeStandard,
  )..addListener(_suivreCalage);
  List<double> _depart = [0, 0];
  List<double> _arrivee = [0, 0];

  late final AnimationController _recadrage = AnimationController(
    vsync: this,
    duration: _dureeLongue,
  )..addListener(_suivreRecadrage);
  FenetreFrise _fenetreDepart = (debut: 0, fin: 0);
  FenetreFrise _fenetreArrivee = (debut: 0, fin: 0);

  /// Élargissement ou resserrement de la frise pendant le geste (R13).
  late final Ticker _elargissement = createTicker(_ajusterFenetre);
  Duration _dernierPas = Duration.zero;

  /// Dernier titre affiché, gardé pendant qu'il s'estompe.
  String? _dernierTitre;

  FriseEpoques get _frise => widget.frise;

  @override
  void dispose() {
    _elargissement.dispose();
    _calage.dispose();
    _recadrage.dispose();
    super.dispose();
  }

  /// Aligne les poignées et la fenêtre sur la plage partagée quand elle
  /// change ailleurs (lancement, parcours), sans toucher à un geste, un
  /// calage ou un recadrage en cours.
  void _synchroniser(PlageEpoques? plage) {
    if (_tenue != null || _calage.isAnimating || _recadrage.isAnimating) {
      return;
    }
    final i = _frise.indices(plage);
    final bas = math.min(_positions[0], _positions[1]);
    final haut = math.max(_positions[0], _positions[1]);
    if (_fenetre != null && bas == i.depuis && haut == i.jusqua) return;
    _positions
      ..[0] = i.depuis.toDouble()
      ..[1] = i.jusqua.toDouble();
    _fenetre = _frise.cadrer(i.depuis, i.jusqua);
  }

  void _suivreCalage() {
    final t = Curves.easeOut.transform(_calage.value);
    setState(() {
      for (var k = 0; k < 2; k++) {
        _positions[k] = _depart[k] + (_arrivee[k] - _depart[k]) * t;
      }
    });
  }

  void _suivreRecadrage() {
    final t = Curves.easeInOut.transform(_recadrage.value);
    double entre(double a, double b) => a + (b - a) * t;
    setState(
      () => _fenetre = (
        debut: entre(_fenetreDepart.debut, _fenetreArrivee.debut),
        fin: entre(_fenetreDepart.fin, _fenetreArrivee.fin),
      ),
    );
  }

  /// Cale les poignées, publie la plage, puis recadre la frise dessus. Une
  /// poignée [lancee] part vers sa [destination] projetée au lieu de se caler
  /// sous le doigt (R15).
  void _caler({int? lancee, double? destination}) {
    _depart = [..._positions];
    _arrivee = [
      for (var k = 0; k < 2; k++)
        _frise.caler(k == lancee ? destination! : _positions[k]).toDouble(),
    ];
    _calage.duration = lancee == null ? _dureeStandard : _dureeLongue;
    final bas = math.min(_arrivee[0], _arrivee[1]).toInt();
    final haut = math.max(_arrivee[0], _arrivee[1]).toInt();
    ref
        .read(plageEpoquesSelectionProvider.notifier)
        .definir(_frise.plage(bas, haut));
    HapticFeedback.mediumImpact(); // TOK-HAP-FRANC
    _calage.forward(from: 0);
    _fenetreDepart = _fenetre!;
    _fenetreArrivee = _frise.cadrer(bas, haut);
    _recadrage.forward(from: 0);
  }

  /// Place la poignée tenue sous le doigt ; au-delà d'un bord de la frise
  /// visible, elle s'y arrête et l'élargissement démarre ; dans la moitié
  /// centrale, le resserrement démarre (R13).
  void _suivreDoigt() {
    final tenue = _tenue;
    final fenetre = _fenetre;
    if (tenue == null || fenetre == null) return;
    final geo = _Geometrie(_largeur, fenetre);
    _positions[tenue] = geo.position(_doigt);
    if (_ajustement(fenetre) != null && !_elargissement.isActive) {
      _dernierPas = Duration.zero;
      _elargissement.start();
    }
  }

  /// Ce que la frise doit faire sous le doigt : s'élargir vers la fin ou le
  /// début (bord atteint), se resserrer vers son cadrage (poignée dans la
  /// moitié centrale), ou rien (`null`).
  ({bool elargir, bool versLaFin})? _ajustement(FenetreFrise fenetre) {
    final geo = _Geometrie(_largeur, fenetre);
    final bande = geo.bandeBord;
    if (_doigt > geo.x(fenetre.fin) - bande && fenetre.fin < _frise.dernier) {
      return (elargir: true, versLaFin: true);
    }
    if (_doigt < geo.x(fenetre.debut) + bande && fenetre.debut > 0) {
      return (elargir: true, versLaFin: false);
    }
    final relatif =
        (geo.x(_positions[_tenue!]) - geo.x(fenetre.debut)) /
        math.max(geo.x(fenetre.fin) - geo.x(fenetre.debut), 1);
    final cible = _cadrageEnCours();
    final resserrable =
        cible.debut > fenetre.debut + 1e-3 || cible.fin < fenetre.fin - 1e-3;
    if (relatif >= 0.25 && relatif <= 0.75 && resserrable) {
      return (elargir: false, versLaFin: true);
    }
    return null;
  }

  /// Cadrage de la plage telle qu'elle se calerait maintenant (R12).
  FenetreFrise _cadrageEnCours() => _frise.cadrer(
    _frise.caler(math.min(_positions[0], _positions[1])),
    _frise.caler(math.max(_positions[0], _positions[1])),
  );

  /// Un pas de l'élargissement ou du resserrement, à chaque image.
  void _ajusterFenetre(Duration ecoule) {
    final fenetre = _fenetre;
    if (fenetre == null || _tenue == null) return;
    final dt = (ecoule - _dernierPas).inMicroseconds / 1e6;
    _dernierPas = ecoule;
    final ajustement = _ajustement(fenetre);
    if (ajustement == null) {
      _elargissement.stop();
      return;
    }
    final geo = _Geometrie(_largeur, fenetre);
    final FenetreFrise suivante;
    if (ajustement.elargir) {
      // Plus le doigt s'enfonce dans la bande de bord, plus la frise
      // s'élargit vite ; au bout du rail et au-delà, à pleine vitesse.
      final bande = geo.bandeBord;
      final enfoncement = ajustement.versLaFin
          ? _doigt - (geo.x(fenetre.fin) - bande)
          : geo.x(fenetre.debut) + bande - _doigt;
      final profondeur = (enfoncement / bande).clamp(0.15, 1.0);
      suivante = _frise.elargir(
        fenetre,
        versLaFin: ajustement.versLaFin,
        epoques: _vitesseElargissement * profondeur * dt,
      );
    } else {
      // Chaque bord se rapproche de son cadrage, sans jamais reculer.
      final cible = _cadrageEnCours();
      final pas = _vitesseElargissement * dt;
      suivante = (
        debut: math.min(
          fenetre.debut + pas,
          math.max(fenetre.debut, cible.debut),
        ),
        fin: math.max(fenetre.fin - pas, math.min(fenetre.fin, cible.fin)),
      );
    }
    setState(() {
      _fenetre = suivante;
      _suivreDoigt();
    });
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
        borderRadius: BorderRadius.circular(TOK_RADIUS_XXL),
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
            builder: (context, contraintes) {
              _largeur = contraintes.maxWidth;
              return _rail(depuis, jusqua);
            },
          ),
        ],
      ),
    );
  }

  /// Les noms, le rail, les poignées et l'étiquette des dates.
  Widget _rail(int depuis, int jusqua) {
    final fenetre = _fenetre!;
    final geo = _Geometrie(_largeur, fenetre);
    // Une poignée lancée peut viser au-delà de la frise visible pendant
    // qu'elle se recadre : elle reste dessinée sur le rail.
    double vu(double p) => p.clamp(fenetre.debut, fenetre.fin).toDouble();
    final bas = vu(math.min(_positions[0], _positions[1]));
    final haut = vu(math.max(_positions[0], _positions[1]));
    // La poignée la plus à gauche annonce le début, l'autre la fin.
    final debut = _positions[0] <= _positions[1] ? 0 : 1;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Etiquettes(frise: _frise, geo: geo, depuis: depuis, jusqua: jusqua),
        GestureDetector(
          key: const Key('rail-frise'),
          behavior: HitTestBehavior.opaque,
          // Le geste part du point où le doigt s'est posé, pas de celui où
          // le glissé est reconnu : la poignée ne saute pas.
          dragStartBehavior: DragStartBehavior.down,
          onHorizontalDragStart: (d) {
            _calage.stop();
            _recadrage.stop();
            final tenue = _plusProche(geo.position(d.localPosition.dx));
            setState(() {
              _tenue = tenue;
              _ecart = geo.x(_positions[tenue]) - d.localPosition.dx;
              _doigt = d.localPosition.dx + _ecart;
            });
          },
          onHorizontalDragUpdate: (d) {
            setState(() {
              _doigt = d.localPosition.dx + _ecart;
              _suivreDoigt();
            });
          },
          onHorizontalDragEnd: (fin) {
            _elargissement.stop();
            final tenue = _tenue;
            final vitesse = fin.primaryVelocity ?? 0;
            setState(() => _tenue = null);
            if (tenue != null && vitesse.abs() > _vitesseLancer) {
              // Sur sa lancée (R15) : la destination se projette depuis le
              // doigt, dans la frise visible au lâcher, sans s'y limiter.
              // Vers l'autre poignée, très peu d'élan, et elle s'y arrête.
              final autre = _positions[1 - tenue];
              final interieur = (autre - _positions[tenue]) * vitesse > 0;
              final elan = interieur
                  ? _elanInterieurParVitesse
                  : _elanParVitesse;
              var destination = _Geometrie(
                _largeur,
                _fenetre!,
              ).positionBrute(_doigt + vitesse * elan);
              if (interieur) {
                destination = vitesse > 0
                    ? math.min(destination, autre)
                    : math.max(destination, autre);
              }
              _caler(
                lancee: tenue,
                destination: destination.clamp(0, _frise.dernier).toDouble(),
              );
            } else {
              _caler();
            }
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
                    painter: _Rail(
                      geo: geo,
                      dernier: _frise.dernier,
                      bas: bas,
                      haut: haut,
                    ),
                  ),
                ),
                for (var k = 0; k < 2; k++)
                  Positioned(
                    left: geo.x(vu(_positions[k])) - _zonePrise / 2,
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
        _Dates(
          frise: _frise,
          depuis: depuis,
          jusqua: jusqua,
          xDebut: geo.x(bas),
          xFin: geo.x(haut),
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

/// Correspondance entre une position (en époques) et une abscisse, pour la
/// partie visible de la frise : le rail s'arrête à une demi-zone de prise des
/// bords, pour que les poignées des extrémités restent saisissables.
class _Geometrie {
  _Geometrie(this.largeur, this.fenetre);

  final double largeur;
  final FenetreFrise fenetre;

  double get _debut => _zonePrise / 2;
  double get _longueur => math.max(largeur - _zonePrise, 0);
  double get _etendue => fenetre.fin - fenetre.debut;

  /// Largeur d'une époque à l'écran.
  double get pas => _etendue == 0 ? 0 : _longueur / _etendue;

  /// Bande de bord où une poignée tenue élargit la frise (R13, DEC-118) :
  /// une zone de prise, ramenée sous l'écart d'une époque quand la frise est
  /// serrée, pour qu'une poignée au repos, à une époque du bord, n'y soit pas.
  double get bandeBord => math.max(math.min(_zonePrise, pas * 0.75), 1);

  double x(double position) => _debut + (position - fenetre.debut) * pas;

  /// Position sous l'abscisse, hors de la partie visible comprise.
  double positionBrute(double x) =>
      pas == 0 ? fenetre.debut : fenetre.debut + (x - _debut) / pas;

  double position(double x) =>
      positionBrute(x).clamp(fenetre.debut, fenetre.fin).toDouble();
}

/// Noms au-dessus du rail : ceux des périodes en vue large, ceux des époques
/// en vue resserrée (CAP-D1.2 R12). Chaque nom garde sa largeur, centré sur
/// sa période ou son époque et décalé pour rester dans le cadre ; quand deux
/// noms se chevauchent, le plus étendu reste : un nom absent vaut mieux
/// qu'un nom tronqué.
class _Etiquettes extends StatelessWidget {
  const _Etiquettes({
    required this.frise,
    required this.geo,
    required this.depuis,
    required this.jusqua,
  });

  final FriseEpoques frise;
  final _Geometrie geo;

  /// La plage calée, dont les noms ressortent (R5).
  final int depuis;
  final int jusqua;

  @override
  Widget build(BuildContext context) {
    final fenetre = geo.fenetre;
    // Même couleur pour tous (brun doux, 9,1:1) : seule la graisse distingue
    // la plage, en gras (exception d'Inter, TOKENS.md).
    final enAvant = TOK_TYPO_UI_XS.copyWith(
      color: TOK_COLOR_TEXTE_SECONDAIRE,
      fontWeight: FontWeight.w700,
    );
    final discret = TOK_TYPO_UI_XS.copyWith(
      color: TOK_COLOR_TEXTE_SECONDAIRE,
      fontWeight: FontWeight.w400,
    );
    // (nom, centre, priorité) des noms candidats : les bouts de la plage
    // d'abord, puis le reste de la plage, puis les plus étendus.
    final candidats = <(String, double, double)>[];
    if (frise.vueLarge(fenetre)) {
      for (final p in frise.periodes) {
        final rangs = [
          for (final s in p.epoques)
            frise.epoques.indexWhere((e) => e.slug == s),
        ].where((i) => i >= 0).toList();
        if (rangs.isEmpty) continue;
        final debut = math.max(rangs.first - 0.5, fenetre.debut);
        final fin = math.min(rangs.last + 0.5, fenetre.fin);
        if (fin <= debut) continue;
        final dansLaPlage = rangs.last >= depuis && rangs.first <= jusqua;
        final bout = rangs.contains(depuis) || rangs.contains(jusqua);
        candidats.add((
          p.libelle,
          geo.x((debut + fin) / 2),
          (bout ? 200 : 0) + (dansLaPlage ? 100 : 0) + fin - debut,
        ));
      }
    } else {
      for (var i = fenetre.debut.ceil(); i <= fenetre.fin.floor(); i++) {
        final bout = i == depuis || i == jusqua;
        final dansLaPlage = i >= depuis && i <= jusqua;
        candidats.add((
          frise.epoques[i].libelle,
          geo.x(i.toDouble()),
          (bout ? 200 : 0) + (dansLaPlage ? 100 : 0) + 1,
        ));
      }
    }
    candidats.sort((a, b) => b.$3.compareTo(a.$3));
    final herite = DefaultTextStyle.of(context).style;
    final echelle = MediaQuery.textScalerOf(context);
    // nom, gauche, largeur, style
    final places = <(String, double, double, TextStyle)>[];
    for (final (nom, centre, priorite) in candidats) {
      final style = priorite >= 100 ? enAvant : discret;
      // Mesuré comme il sera affiché : style hérité du thème et taille de
      // police du système compris, sinon un libellé déborde ou en touche un
      // autre sur un téléphone à police agrandie.
      final largeur =
          (TextPainter(
            text: TextSpan(text: nom, style: herite.merge(style)),
            textDirection: TextDirection.ltr,
            textScaler: echelle,
            maxLines: 1,
          )..layout()).width.ceilToDouble() +
          1;
      // Plus large que la frise (police très agrandie) : on le tait plutôt
      // que de le couper ; les dates sous la frise restent lisibles.
      if (largeur > geo.largeur) continue;
      final gauche = (centre - largeur / 2)
          .clamp(0.0, math.max(geo.largeur - largeur, 0.0))
          .toDouble();
      // Un écart franc entre deux noms, pour qu'ils ne se lisent pas comme
      // un seul (« Préhistoire Moyen Âge »).
      final libre = places.every(
        (p) =>
            gauche + largeur + TOK_SPACE_LG <= p.$2 ||
            p.$2 + p.$3 + TOK_SPACE_LG <= gauche,
      );
      if (libre) places.add((nom, gauche, largeur, style));
    }
    return SizedBox(
      key: const Key('etiquettes-frise'),
      height:
          echelle.scale(enAvant.fontSize ?? TOK_SPACE_MD) *
          (enAvant.height ?? 1),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final (nom, gauche, _, style) in places)
            Positioned(
              left: gauche,
              top: 0,
              child: Text(nom, style: style, maxLines: 1, softWrap: false),
            ),
        ],
      ),
    );
  }
}

/// Rail sable, plage en orange, une marque verticale par époque visible.
class _Rail extends CustomPainter {
  _Rail({
    required this.geo,
    required this.dernier,
    required this.bas,
    required this.haut,
  });

  final _Geometrie geo;
  final int dernier;
  final double bas;
  final double haut;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final fenetre = geo.fenetre;
    final rayon = const Radius.circular(_epaisseurRail / 2);
    canvas.drawRRect(
      RRect.fromLTRBR(
        geo.x(fenetre.debut),
        y - _epaisseurRail / 2,
        geo.x(fenetre.fin),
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
    for (var i = fenetre.debut.ceil(); i <= fenetre.fin.floor(); i++) {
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
      ancien.bas != bas ||
      ancien.haut != haut ||
      ancien.geo.fenetre != geo.fenetre ||
      ancien.geo.largeur != geo.largeur;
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

/// Sous chaque poignée, la date de son bord (R5) ; un seul bloc centré quand
/// les poignées sont superposées ou trop proches pour deux. Les noms sont
/// tous au-dessus du rail. Les blocs peuvent déborder de 8 px dans la marge
/// de la carte pour rester alignés sur leur poignée.
class _Dates extends StatelessWidget {
  const _Dates({
    required this.frise,
    required this.depuis,
    required this.jusqua,
    required this.xDebut,
    required this.xFin,
  });

  final FriseEpoques frise;
  final int depuis;
  final int jusqua;
  final double xDebut;
  final double xFin;

  static final _style = TOK_TYPO_UI_MD.copyWith(
    color: TOK_COLOR_TEXTE_SECONDAIRE,
  );

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _style.fontSize! * _style.height!,
      child: LayoutBuilder(
        builder: (context, contraintes) {
          final largeur = contraintes.maxWidth;
          final debut = _annee(frise.epoques[depuis].borneDebut);
          final fin = _annee(frise.epoques[jusqua].borneFin);
          final gauche = _place(debut, xDebut, largeur);
          final droite = _place(fin, xFin, largeur);
          final separes =
              depuis != jusqua &&
              gauche.$1 + gauche.$2 + TOK_SPACE_SM <= droite.$1;
          final plage = _datesPlage(frise, depuis, jusqua);
          final blocs = separes
              ? [
                  (const Key('dates-debut'), debut, gauche.$1),
                  (const Key('dates-fin'), fin, droite.$1),
                ]
              : [
                  (
                    const Key('dates-plage'),
                    plage,
                    _place(plage, (xDebut + xFin) / 2, largeur).$1,
                  ),
                ];
          return Stack(
            clipBehavior: Clip.none,
            children: [
              for (final (cle, date, left) in blocs)
                Positioned(
                  left: left,
                  top: 0,
                  child: Text(
                    date,
                    key: cle,
                    style: _style,
                    maxLines: 1,
                    softWrap: false,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  /// Bord gauche et largeur d'un bloc centré sur [centre], gardé dans la
  /// carte, à 8 px au plus dans son rembourrage.
  (double, double) _place(String texte, double centre, double largeur) {
    final l =
        (TextPainter(
          text: TextSpan(text: texte, style: _style),
          textDirection: TextDirection.ltr,
          maxLines: 1,
        )..layout()).width.ceilToDouble() +
        1;
    final gauche = (centre - l / 2)
        .clamp(
          -TOK_SPACE_SM,
          math.max(largeur + TOK_SPACE_SM - l, -TOK_SPACE_SM),
        )
        .toDouble();
    return (gauche, l);
  }
}

/// « 476 – 1492 », « 680 av. J.-C. – 476 » (années négatives = avant J.-C.).
String _datesPlage(FriseEpoques frise, int depuis, int jusqua) =>
    '${_annee(frise.epoques[depuis].borneDebut)} – '
    '${_annee(frise.epoques[jusqua].borneFin)}';

String _annee(int annee) => annee < 0 ? '${-annee} av. J.-C.' : '$annee';
