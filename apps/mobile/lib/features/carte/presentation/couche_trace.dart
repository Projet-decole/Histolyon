import 'dart:math' as math;

import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/widgets.dart';
import 'package:maplibre/maplibre.dart' show MapCamera;

import '../../../core/trace/position_balade.dart';
import '../../../core/trace/projection.dart';
import '../../../core/trace/trace_parcours.dart';
import '../domain/parcours_sur_carte.dart';

/// Le tracé du parcours, sous les pins (COMP-TRACE-PARCOURS). À placer dans
/// `MapLibreMap.children` : il suit la caméra. Pendant un trajet, le trait
/// plein avance, ou recule, avec [position] (TOK-CHO-TRAJET-ETAPE).
///
/// Dessiné par Flutter plutôt que par une couche MapLibre : l'avancée du trait
/// s'anime image par image. La carte n'a ni rotation ni inclinaison
/// (CAP-D1.1), la projection tient donc en deux lignes.
class CoucheTrace extends StatelessWidget {
  const CoucheTrace({super.key, required this.parcours, this.position});

  final ParcoursSurCarte parcours;
  final ValueListenable<PositionBalade?>? position;

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.maybeOf(context);
    if (camera == null) return const SizedBox.shrink();
    return IgnorePointer(
      child: CustomPaint(
        size: Size.infinite,
        painter: PeintreTraceCarte(
          segments: parcours.segments,
          lon: camera.center.lon,
          lat: camera.center.lat,
          zoom: camera.zoom,
          courante: parcours.courante,
          position: position,
        ),
      ),
    );
  }
}

/// Rayons de la tête du tracé (le disque, sa bordure, son halo) et de l'onde
/// qui part du pin à l'arrivée.
const _tete = TOK_SPACE_SM - 1;
const _bordTete = TOK_SPACE_SM + 2;
const _halo = TOK_SPACE_XL - 2;
const _onde = 2 * TOK_SPACE_XXL - TOK_SPACE_XS;

/// Place les [segments] à l'écran pour une caméra centrée sur [lon], [lat].
class PeintreTraceCarte extends CustomPainter {
  PeintreTraceCarte({
    required this.segments,
    required this.lon,
    required this.lat,
    required this.zoom,
    required this.courante,
    this.position,
  }) : super(repaint: position);

  final List<List<PointTrace>> segments;
  final double lon;
  final double lat;
  final double zoom;
  final int courante;
  final ValueListenable<PositionBalade?>? position;

  Offset _aLEcran(PointTrace p, Size taille) {
    final monde = 512 * math.pow(2, zoom).toDouble();
    return taille.center(Offset.zero) +
        Offset(
          (xMercator(p.lon) - xMercator(lon)) * monde,
          (yMercator(p.lat) - yMercator(lat)) * monde,
        );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final ecran = [
      for (final s in segments) [for (final p in s) _aLEcran(p, size)],
    ];
    final p = position?.value;
    final arrivee = p?.depuisArrivee;
    if (p != null && arrivee != null && ecran.isNotEmpty) {
      _dessinerOnde(
        canvas,
        p.cible == 0 ? ecran.first.first : ecran[p.cible - 1].last,
        arrivee / 0.6,
      );
    }
    final avancement = p?.avancement ?? courante.toDouble();
    peindreTrace(canvas, ecran, avancement);
    // Au repos, pas de tête : le pin la cache.
    if (p == null || p.temps == 0 || ecran.isEmpty) return;
    final i = avancement.ceil().clamp(1, ecran.length) - 1;
    final chemin = Path()..addPolygon(ecran[i], false);
    final m = chemin.computeMetrics().firstOrNull;
    final tete = m?.getTangentForOffset(m.length * (avancement - i));
    if (tete == null) return;
    // Elle sort du pin quitté, et le pin visé l'absorbe.
    final taille =
        (p.temps / 0.25).clamp(0.0, 1.0) *
        (1 - ((arrivee ?? 0) / 0.12).clamp(0.0, 1.0));
    for (final (rayon, couleur) in [
      (_halo, TOK_COLOR_PRIMARY.withValues(alpha: 0.18)),
      (_bordTete, TOK_COLOR_BLANC_NARRATIF),
      (_tete, TOK_COLOR_PRIMARY),
    ]) {
      canvas.drawCircle(
        tete.position,
        rayon * taille,
        Paint()..color = couleur,
      );
    }
  }

  void _dessinerOnde(Canvas canvas, Offset lieu, double u) {
    if (u <= 0 || u >= 1) return;
    canvas.drawCircle(
      lieu,
      TOK_SPACE_SM +
          (_onde - TOK_SPACE_SM) * (1 - math.pow(1 - u, 3).toDouble()),
      Paint()..color = TOK_COLOR_PRIMARY.withValues(alpha: 0.32 * (1 - u)),
    );
  }

  @override
  bool shouldRepaint(PeintreTraceCarte ancien) =>
      ancien.lon != lon ||
      ancien.lat != lat ||
      ancien.zoom != zoom ||
      ancien.courante != courante ||
      ancien.position != position ||
      !identical(ancien.segments, segments);
}
