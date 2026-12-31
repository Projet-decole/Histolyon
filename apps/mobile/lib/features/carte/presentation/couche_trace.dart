import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:maplibre/maplibre.dart' show MapCamera;

import '../../../core/trace/projection.dart';
import '../../../core/trace/trace_parcours.dart';
import '../domain/parcours_sur_carte.dart';
import 'mouvement.dart';

/// Le tracé du parcours, sous les pins (COMP-TRACE-PARCOURS). À placer dans
/// `MapLibreMap.children` : il suit la caméra. Quand l'étape courante change,
/// le trait plein avance (ou recule) jusqu'à elle.
///
/// Dessiné par Flutter plutôt que par une couche MapLibre : l'avancée du trait
/// s'anime image par image. La carte n'a ni rotation ni inclinaison
/// (CAP-D1.1), la projection tient donc en deux lignes.
class CoucheTrace extends StatefulWidget {
  const CoucheTrace({super.key, required this.parcours});

  final ParcoursSurCarte parcours;

  @override
  State<CoucheTrace> createState() => _CoucheTraceState();
}

class _CoucheTraceState extends State<CoucheTrace>
    with SingleTickerProviderStateMixin {
  late final AnimationController _avancement = AnimationController.unbounded(
    vsync: this,
    value: widget.parcours.courante.toDouble(),
  );

  @override
  void didUpdateWidget(CoucheTrace ancien) {
    super.didUpdateWidget(ancien);
    final cible = widget.parcours.courante.toDouble();
    if (widget.parcours.id != ancien.parcours.id) {
      _avancement.value = cible;
    } else if (widget.parcours.courante != ancien.parcours.courante) {
      _avancement.animateTo(
        cible,
        duration: dureeAdaptee(context, dureeLongue),
        curve: courbeBascule,
      );
    }
  }

  @override
  void dispose() {
    _avancement.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.maybeOf(context);
    if (camera == null) return const SizedBox.shrink();
    return IgnorePointer(
      child: CustomPaint(
        size: Size.infinite,
        painter: PeintreTraceCarte(
          segments: widget.parcours.segments,
          lon: camera.center.lon,
          lat: camera.center.lat,
          zoom: camera.zoom,
          avancement: _avancement,
        ),
      ),
    );
  }
}

/// Place les [segments] à l'écran pour une caméra centrée sur [lon], [lat].
class PeintreTraceCarte extends CustomPainter {
  PeintreTraceCarte({
    required this.segments,
    required this.lon,
    required this.lat,
    required this.zoom,
    required this.avancement,
  }) : super(repaint: avancement);

  final List<List<PointTrace>> segments;
  final double lon;
  final double lat;
  final double zoom;
  final Animation<double> avancement;

  Offset position(PointTrace p, Size taille) {
    final monde = 512 * math.pow(2, zoom).toDouble();
    return taille.center(Offset.zero) +
        Offset(
          (xMercator(p.lon) - xMercator(lon)) * monde,
          (yMercator(p.lat) - yMercator(lat)) * monde,
        );
  }

  @override
  void paint(Canvas canvas, Size size) => peindreTrace(canvas, [
    for (final s in segments) [for (final p in s) position(p, size)],
  ], avancement.value);

  @override
  bool shouldRepaint(PeintreTraceCarte ancien) =>
      ancien.lon != lon ||
      ancien.lat != lat ||
      ancien.zoom != zoom ||
      !identical(ancien.segments, segments);
}
