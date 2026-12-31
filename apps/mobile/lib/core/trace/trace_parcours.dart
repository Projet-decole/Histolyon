import 'dart:ui';

import 'package:design_tokens/design_tokens.dart';

/// Épaisseur du trait, et de la bordure claire qui le détache du fond.
const _epaisseur = TOK_SPACE_XS;
const _bordure = TOK_SPACE_XS / 2;

/// Pointillé du chemin à venir : un point rond tous les deux diamètres.
const _pasPointille = TOK_SPACE_SM;

/// Ce qui est parcouru et ce qui reste d'un tracé. [segments] : un chemin par
/// paire d'étapes. [avancement] se compte en étapes : 1,5 veut dire « le
/// premier chemin en entier, la moitié du deuxième ».
({List<Path> fait, List<Path> reste}) partager(
  List<List<Offset>> segments,
  double avancement,
) {
  final fait = <Path>[];
  final reste = <Path>[];
  for (final (i, points) in segments.indexed) {
    if (points.length < 2) continue;
    final part = (avancement - i).clamp(0.0, 1.0);
    final chemin = Path()..addPolygon(points, false);
    if (part == 0) {
      reste.add(chemin);
    } else if (part == 1) {
      fait.add(chemin);
    } else {
      for (final m in chemin.computeMetrics()) {
        fait.add(m.extractPath(0, m.length * part));
        reste.add(m.extractPath(m.length * part, m.length));
      }
    }
  }
  return (fait: fait, reste: reste);
}

/// Dessine le tracé d'un parcours (COMP-TRACE-PARCOURS) : plein là où l'on est
/// passé, en pointillé là où l'on va. La forme porte l'état, pas la couleur
/// seule.
void peindreTrace(
  Canvas canvas,
  List<List<Offset>> segments,
  double avancement, {
  double echelle = 1,
}) {
  final (:fait, :reste) = partager(segments, avancement);
  final trait = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final bord = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = TOK_COLOR_BLANC_NARRATIF
    ..strokeWidth = (_epaisseur + 2 * _bordure) * echelle;
  for (final chemin in reste) {
    canvas.drawPath(chemin, bord);
  }
  for (final chemin in fait) {
    canvas.drawPath(chemin, bord);
  }
  final point = Paint()..color = TOK_COLOR_PRIMARY;
  final pas = _pasPointille * echelle;
  for (final chemin in reste) {
    for (final m in chemin.computeMetrics()) {
      // Pas ajusté pour qu'un point tombe à chaque bout.
      final n = (m.length / pas).round().clamp(1, 2000);
      for (var i = 0; i <= n; i++) {
        final t = m.getTangentForOffset(m.length * i / n);
        if (t != null) {
          canvas.drawCircle(t.position, _epaisseur / 2 * echelle, point);
        }
      }
    }
  }
  trait
    ..color = TOK_COLOR_PRIMARY
    ..strokeWidth = _epaisseur * echelle;
  for (final chemin in fait) {
    canvas.drawPath(chemin, trait);
  }
}
