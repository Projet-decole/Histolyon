import 'package:flutter/widgets.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

/// Une surface Flutter posée sur la scène 3D : le carré de la fiche, les
/// boutons et la légende du plein écran (#229).
///
/// Sur le web, la visionneuse est un élément HTML placé sous le canevas
/// Flutter : elle prenait les clics destinés aux boutons posés sur elle (la
/// vignette ne s'agrandissait pas). Sur le web, un intercepteur arrête les
/// gestes au bord de la surface ; sur Android, rien ne change.
class AuDessusDeLaScene extends StatelessWidget {
  const AuDessusDeLaScene({super.key, required this.web, required this.child});

  final bool web;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      web ? PointerInterceptor(child: child) : child;
}
