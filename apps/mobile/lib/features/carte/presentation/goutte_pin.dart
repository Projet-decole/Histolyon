import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

/// Taille de la goutte d'un pin (COMP-PIN) : largeur et hauteur, pointe en
/// bas sur le lieu.
const Size tailleGoutte = Size(TOK_SPACE_XXL, TOK_SPACE_XXL + TOK_SPACE_SM);

/// La goutte d'un pin, à la couleur de sa provenance (R4), avec son [enfant]
/// (l'icône de catégorie) centré dans la tête. Contour clair et ombre pour
/// se détacher du fond de carte.
class GouttePin extends StatelessWidget {
  const GouttePin({
    super.key,
    required this.couleur,
    this.contour = TOK_COLOR_BLANC_NARRATIF,
    required this.enfant,
  });

  final Color couleur;
  final Color contour;
  final Widget enfant;

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: tailleGoutte,
    child: CustomPaint(
      painter: _PeintreGoutte(couleur, contour),
      child: Align(alignment: const Alignment(0, -0.35), child: enfant),
    ),
  );
}

class _PeintreGoutte extends CustomPainter {
  const _PeintreGoutte(this.couleur, this.contour);

  final Color couleur;
  final Color contour;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final pointe = Offset(r, size.height);
    // Tête ronde, puis deux flancs tangents qui rejoignent la pointe.
    final chemin = Path()
      ..moveTo(pointe.dx, pointe.dy)
      ..quadraticBezierTo(0, size.height * 0.62, 0, r)
      ..arcToPoint(Offset(size.width, r), radius: Radius.circular(r))
      ..quadraticBezierTo(size.width, size.height * 0.62, pointe.dx, pointe.dy)
      ..close();
    canvas.drawShadow(chemin, TOK_SHADOW_MD.color, 3, false);
    canvas.drawPath(chemin, Paint()..color = couleur);
    canvas.drawPath(
      chemin,
      Paint()
        ..color = contour
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_PeintreGoutte ancien) =>
      ancien.couleur != couleur || ancien.contour != contour;
}
