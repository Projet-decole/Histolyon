import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../trace/projection.dart';
import '../trace/trace_parcours.dart';
import 'fond_dessine.dart';
import 'goutte_pin.dart';

/// Attribution courte des dessins et de la carte : licence ODbL
/// d'OpenStreetMap, et Protomaps pour les tuiles.
const texteAttribution = '© OpenStreetMap · Protomaps';

/// Une goutte posée sur le dessin.
typedef RepereDessine = ({
  PointTrace lieu,
  bool pleine,
  bool grande,
  Widget Function(Color encre) signe,
});

/// Échelle de la goutte mise en avant, comme l'étape courante sur la carte.
const _agrandissement = 1.4;

/// Mètres par point logique quand on montre un seul lieu : quelques rues.
const _metresParPoint = 0.8;

/// Largeur du monde à l'équateur, en mètres.
const _tourDeLaTerre = 40075016.7;

/// Un dessin de Lyon aux couleurs de la carte (DEC-124) : le fond, un tracé
/// et des gouttes. Il ne se déplace pas et ne charge pas de tuiles ; il sert
/// d'illustration là où une seconde carte interactive serait de trop.
///
/// Cadré sur [cadrage] ; un seul point montre les rues autour.
class CarteDessinee extends ConsumerStatefulWidget {
  const CarteDessinee({
    super.key,
    required this.libelle,
    required this.cadrage,
    this.segments = const [],
    this.avancement = 0,
    this.reperes = const [],
    this.marges = EdgeInsets.zero,
  });

  /// Lu par le lecteur d'écran, à la place du dessin.
  final String libelle;
  final List<PointTrace> cadrage;

  /// Un chemin par paire d'étapes, voir `peindreTrace`.
  final List<List<PointTrace>> segments;
  final double avancement;
  final List<RepereDessine> reperes;

  /// Ce qui couvre les bords du dessin (barre d'état, feuille).
  final EdgeInsets marges;

  @override
  ConsumerState<CarteDessinee> createState() => _CarteDessineeState();
}

class _CarteDessineeState extends ConsumerState<CarteDessinee> {
  /// Le fond déjà dessiné, et ce pour quoi il l'a été : des milliers de
  /// bâtiments ne se redessinent pas à chaque image d'un défilement.
  ui.Image? _image;
  Object? _cle;

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  ui.Image _fond(FondDessine fond, VueDessin vue, Size taille, double densite) {
    final cle = (identityHashCode(fond), vue, taille, densite);
    if (_cle == cle && _image != null) return _image!;
    _cle = cle;
    final enregistreur = ui.PictureRecorder();
    final toile = Canvas(enregistreur)..scale(densite);
    peindreFond(toile, taille, fond, vue);
    final dessin = enregistreur.endRecording();
    final image = dessin.toImageSync(
      (taille.width * densite).ceil(),
      (taille.height * densite).ceil(),
    );
    dessin.dispose();
    _image?.dispose();
    return _image = image;
  }

  @override
  Widget build(BuildContext context) {
    final fond = ref.watch(fondDessineProvider).value;
    final densite = MediaQuery.devicePixelRatioOf(context);
    return Semantics(
      container: true,
      image: true,
      label: widget.libelle,
      excludeSemantics: true,
      child: ColoredBox(
        color: TOK_COLOR_FOND_PRINCIPAL,
        child: LayoutBuilder(
          builder: (context, contraintes) {
            final taille = contraintes.biggest;
            if (taille.isEmpty || widget.cadrage.isEmpty) {
              return const SizedBox.expand();
            }
            final vue = VueDessin.cadrer(widget.cadrage, taille, widget.marges);
            final gouttes = [
              for (final r in widget.reperes)
                (vue.placer(r.lieu), r.grande ? _agrandissement : 1.0),
            ];
            final segments = [
              for (final s in widget.segments)
                [for (final p in s) vue.placer(p)],
            ];
            return ClipRect(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (fond != null)
                    RawImage(
                      image: _fond(fond, vue, taille, densite),
                      fit: BoxFit.fill,
                    ),
                  if (fond != null)
                    CustomPaint(
                      painter: _Noms(
                        fond,
                        vue,
                        [for (final (p, e) in gouttes) cadreGoutte(p, e)],
                        segments,
                        widget.marges,
                      ),
                    ),
                  CustomPaint(painter: _Trace(segments, widget.avancement)),
                  // La première étape passe devant les suivantes.
                  for (final (i, r) in widget.reperes.indexed.toList().reversed)
                    Positioned.fromRect(
                      rect: cadreGoutte(gouttes[i].$1, 1),
                      child: Transform.scale(
                        scale: gouttes[i].$2,
                        alignment: Alignment.bottomCenter,
                        child: GouttePin(
                          couleur: r.pleine
                              ? TOK_COLOR_PRIMARY
                              : TOK_COLOR_BLANC_NARRATIF,
                          contour: r.pleine
                              ? TOK_COLOR_BLANC_NARRATIF
                              : TOK_COLOR_PRIMARY,
                          enfant: r.signe(
                            r.pleine
                                ? TOK_COLOR_BLANC_NARRATIF
                                : TOK_COLOR_PRIMARY_FONCE,
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    right: 0,
                    bottom: widget.marges.bottom,
                    child: const MentionAttribution(),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Le numéro d'une étape dans sa goutte, qui ne grandit pas avec le texte du
/// téléphone.
Widget Function(Color) signeNumero(int numero) =>
    (encre) => Text(
      '$numero',
      textScaler: TextScaler.noScaling,
      style: TOK_TYPO_UI_SM.copyWith(color: encre, fontWeight: FontWeight.w700),
    );

/// L'attribution, petite, sur un parchemin translucide (CARTE.md R3).
class MentionAttribution extends StatelessWidget {
  const MentionAttribution({super.key});

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: TOK_COLOR_FOND_PRINCIPAL.withValues(
        alpha: TOK_OPACITY_BACKDROP_M8,
      ),
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(TOK_RADIUS_MD),
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: TOK_SPACE_SM,
        vertical: TOK_SPACE_XS / 2,
      ),
      child: Text(
        texteAttribution,
        // Un signe de la carte, comme les numéros : il ne grandit pas avec le
        // texte du téléphone, sinon il la couvrirait.
        textScaler: TextScaler.noScaling,
        style: TOK_TYPO_UI_XS.copyWith(
          color: TOK_COLOR_TEXTE_SECONDAIRE,
          fontWeight: FontWeight.w400,
        ),
      ),
    ),
  );
}

/// Le cadre d'une goutte dont la pointe est en [pointe].
Rect cadreGoutte(Offset pointe, double echelle) => Rect.fromLTWH(
  pointe.dx - tailleGoutte.width / 2 * echelle,
  pointe.dy - tailleGoutte.height * echelle,
  tailleGoutte.width * echelle,
  tailleGoutte.height * echelle,
);

/// Où le dessin regarde : [monde] points logiques pour la largeur du monde,
/// [coin] est le bord haut gauche.
class VueDessin {
  const VueDessin(this.monde, this.coin);

  /// Tous les [points] visibles, leur goutte comprise, hors des [marges].
  factory VueDessin.cadrer(
    List<PointTrace> points,
    Size taille,
    EdgeInsets marges,
  ) {
    final xs = [for (final p in points) xMercator(p.lon)];
    final ys = [for (final p in points) yMercator(p.lat)];
    final (ouest, est) = (xs.reduce(math.min), xs.reduce(math.max));
    final (nord, sud) = (ys.reduce(math.min), ys.reduce(math.max));
    // La goutte dépasse au-dessus de son lieu et de chaque côté.
    final libre = Rect.fromLTRB(
      marges.left + tailleGoutte.width / 2 + TOK_SPACE_LG,
      marges.top + tailleGoutte.height + TOK_SPACE_SM,
      taille.width - marges.right - tailleGoutte.width / 2 - TOK_SPACE_LG,
      taille.height - marges.bottom - TOK_SPACE_XL,
    );
    final lat = points.first.lat * math.pi / 180;
    var monde = _tourDeLaTerre * math.cos(lat) / _metresParPoint;
    if (est > ouest) {
      monde = math.min(monde, math.max(libre.width, 1) / (est - ouest));
    }
    if (sud > nord) {
      monde = math.min(monde, math.max(libre.height, 1) / (sud - nord));
    }
    final milieu = Offset((ouest + est) / 2, (nord + sud) / 2) * monde;
    return VueDessin(monde, milieu - libre.center);
  }

  final double monde;
  final Offset coin;

  /// Zoom équivalent sur la carte (tuiles de 512 points).
  double get zoom => math.log(monde / 512) / math.ln2;

  Offset placer(PointTrace p) =>
      Offset(xMercator(p.lon), yMercator(p.lat)) * monde - coin;

  @override
  bool operator ==(Object other) =>
      other is VueDessin && other.monde == monde && other.coin == coin;

  @override
  int get hashCode => Object.hash(monde, coin);
}

/// Largeur d'une voie selon le zoom, la même que sur la carte
/// (`style_carte.dart`).
double _largeur(double zoom, double a12, double a18) {
  final part = (math.pow(1.6, zoom - 12) - 1) / (math.pow(1.6, 6) - 1);
  return math.max(a12 + (a18 - a12) * part, a12);
}

/// Le fond aux couleurs et dans l'ordre de `style_carte.dart`.
void peindreFond(Canvas canvas, Size taille, FondDessine fond, VueDessin vue) {
  canvas.drawRect(
    Offset.zero & taille,
    Paint()..color = TOK_COLOR_FOND_PRINCIPAL,
  );
  final echelle = vue.monde / fond.echelle;
  final decalage = vue.coin - fond.origine * echelle;
  final cadre = (decalage & taille);
  final visible = Rect.fromLTRB(
    cadre.left / echelle,
    cadre.top / echelle,
    cadre.right / echelle,
    cadre.bottom / echelle,
  ).inflate(TOK_SPACE_XL / echelle);

  canvas
    ..save()
    ..translate(-decalage.dx, -decalage.dy)
    ..scale(echelle);
  void surface(String couche, Color couleur) => canvas.drawPath(
    fond.chemin(couche, visible, ferme: true),
    Paint()..color = couleur,
  );
  void voies(String couche, double a12, double a18) {
    final chemin = fond.chemin(couche, visible, ferme: false);
    final largeur = _largeur(vue.zoom, a12, a18);
    for (final (epaisseur, couleur) in [
      (largeur + 1, TOK_COLOR_FOND_TERTIAIRE),
      (largeur, TOK_COLOR_BLANC_NARRATIF),
    ]) {
      canvas.drawPath(
        chemin,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = epaisseur / echelle
          ..color = couleur,
      );
    }
  }

  surface('eau', TOK_COLOR_FONCTIONNEL_INFO.withValues(alpha: 0.32));
  surface('sol', TOK_COLOR_FOND_PRINCIPAL);
  surface('vegetation', TOK_COLOR_FONCTIONNEL_SUCCES.withValues(alpha: 0.22));
  surface('batiments', TOK_COLOR_FOND_SECONDAIRE);
  voies('voies_mineures', 0.4, 9);
  voies('voies_majeures', 1.2, 16);
  canvas.restore();
}

/// Les noms de quartiers qui ont la place de se lire : un nom qui passerait
/// sous une goutte, sous le tracé, sur un autre nom ou hors du cadre se tait.
class _Noms extends CustomPainter {
  const _Noms(this.fond, this.vue, this.gouttes, this.segments, this.marges);

  final FondDessine fond;
  final VueDessin vue;
  final List<Rect> gouttes;
  final List<List<Offset>> segments;
  final EdgeInsets marges;

  @override
  void paint(Canvas canvas, Size size) {
    final cadre = marges.deflateRect(Offset.zero & size).deflate(TOK_SPACE_SM);
    final pris = [
      ...gouttes,
      // L'attribution, dans son coin.
      Rect.fromLTRB(
        size.width / 2,
        cadre.bottom - TOK_SPACE_LG,
        size.width,
        size.height,
      ),
    ];
    final echelle = vue.monde / fond.echelle;
    for (final (:lieu, :nom) in fond.noms) {
      final centre = (fond.origine + lieu) * echelle - vue.coin;
      if (!cadre.contains(centre)) continue;
      final style = TOK_TYPO_UI_SM.copyWith(color: TOK_COLOR_TEXTE_SECONDAIRE);
      final texte = TextPainter(
        text: TextSpan(text: nom, style: style),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: TOK_SPACE_XXXL * 2);
      final place = Rect.fromCenter(
        center: centre,
        width: texte.width,
        height: texte.height,
      ).inflate(TOK_SPACE_XS);
      final libre =
          cadre.contains(place.topLeft) &&
          cadre.contains(place.bottomRight) &&
          !pris.any(place.overlaps) &&
          !segments.any((s) => _traverse(s, place));
      if (libre) {
        pris.add(place);
        final coin = place.topLeft + const Offset(TOK_SPACE_XS, TOK_SPACE_XS);
        final halo = TextPainter(
          text: TextSpan(
            text: nom,
            style: TOK_TYPO_UI_SM.copyWith(
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = TOK_SPACE_XS
                ..strokeJoin = StrokeJoin.round
                ..color = TOK_COLOR_FOND_PRINCIPAL,
            ),
          ),
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: TOK_SPACE_XXXL * 2);
        halo
          ..paint(canvas, coin)
          ..dispose();
        texte.paint(canvas, coin);
      }
      texte.dispose();
    }
  }

  /// Le chemin passe-t-il dans [place] ? Regardé tous les quelques points.
  static bool _traverse(List<Offset> chemin, Rect place) {
    for (var i = 1; i < chemin.length; i++) {
      final (a, b) = (chemin[i - 1], chemin[i]);
      final pas = ((b - a).distance / TOK_SPACE_XS).ceil();
      for (var k = 0; k <= pas; k++) {
        if (place.contains(Offset.lerp(a, b, pas == 0 ? 0 : k / pas)!)) {
          return true;
        }
      }
    }
    return false;
  }

  @override
  bool shouldRepaint(_Noms ancien) => ancien.fond != fond || ancien.vue != vue;
}

class _Trace extends CustomPainter {
  const _Trace(this.segments, this.avancement);

  final List<List<Offset>> segments;
  final double avancement;

  @override
  void paint(Canvas canvas, Size size) =>
      peindreTrace(canvas, segments, avancement);

  @override
  bool shouldRepaint(_Trace ancien) => true;
}
