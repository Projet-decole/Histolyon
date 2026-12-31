import 'dart:math' as math;

import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/widgets.dart';

import '../../../core/trace/projection.dart';
import '../../../core/trace/trace_parcours.dart';
import '../domain/catalogue_parcours.dart';

/// Rayon d'un numéro d'étape sur le dessin.
const _rayon = TOK_SPACE_MD;

/// Le dessin du parcours (CAP-D3.3 R3) : son tracé et ses étapes numérotées,
/// cadrés dans l'espace donné. Les mêmes signes que sur la carte : plein pour
/// ce qui est fait, clair et pointillé pour ce qui reste.
class VignetteTrace extends StatelessWidget {
  const VignetteTrace({
    super.key,
    required this.parcours,
    this.lues = const {},
    this.avancement = 0,
  });

  final Parcours parcours;

  /// Index des étapes lues.
  final Set<int> lues;

  /// Part du tracé en trait plein, en étapes.
  final double avancement;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: 'Dessin du trajet, ${parcours.etapes.length} étapes',
    child: ColoredBox(
      color: TOK_COLOR_FOND_SECONDAIRE,
      child: CustomPaint(
        size: Size.infinite,
        painter: _Peintre(parcours, lues, avancement),
      ),
    ),
  );
}

class _Peintre extends CustomPainter {
  const _Peintre(this.parcours, this.lues, this.avancement);

  final Parcours parcours;
  final Set<int> lues;
  final double avancement;

  @override
  void paint(Canvas canvas, Size size) {
    final etapes = parcours.etapes;
    if (etapes.isEmpty) return;
    final points = [
      for (final e in etapes) ...[e.lieu, ...e.trace],
    ];
    final xs = [for (final p in points) xMercator(p.lon)];
    final ys = [for (final p in points) yMercator(p.lat)];
    final (ouest, est) = (xs.reduce(math.min), xs.reduce(math.max));
    final (nord, sud) = (ys.reduce(math.min), ys.reduce(math.max));
    const marge = _rayon + TOK_SPACE_MD;
    final echelle = math.min(
      (size.width - 2 * marge) / math.max(est - ouest, 1e-9),
      (size.height - 2 * marge) / math.max(sud - nord, 1e-9),
    );
    Offset place(PointTrace p) =>
        size.center(Offset.zero) +
        Offset(
              xMercator(p.lon) - (ouest + est) / 2,
              yMercator(p.lat) - (nord + sud) / 2,
            ) *
            echelle;

    peindreTrace(canvas, [
      for (var i = 1; i < etapes.length; i++)
        [
          for (final p
              in etapes[i].trace.length > 1
                  ? etapes[i].trace
                  : [etapes[i - 1].lieu, etapes[i].lieu])
            place(p),
        ],
    ], avancement);

    for (final (i, e) in etapes.indexed.toList().reversed) {
      final centre = place(e.lieu);
      final lue = lues.contains(i);
      canvas
        ..drawCircle(
          centre,
          _rayon,
          Paint()..color = lue ? TOK_COLOR_PRIMARY : TOK_COLOR_BLANC_NARRATIF,
        )
        ..drawCircle(
          centre,
          _rayon,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = TOK_SPACE_XS / 2
            ..color = lue ? TOK_COLOR_BLANC_NARRATIF : TOK_COLOR_PRIMARY,
        );
      final numero = TextPainter(
        text: TextSpan(
          text: '${i + 1}',
          style: TOK_TYPO_UI_SM.copyWith(
            color: lue ? TOK_COLOR_BLANC_NARRATIF : TOK_COLOR_PRIMARY_FONCE,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      numero.paint(canvas, centre - numero.size.center(Offset.zero));
      numero.dispose();
    }
  }

  @override
  bool shouldRepaint(_Peintre ancien) =>
      ancien.parcours != parcours ||
      ancien.lues != lues ||
      ancien.avancement != avancement;
}
