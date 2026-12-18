import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

/// Une surface Flutter posée sur la carte : l'aperçu d'un pin, le slider
/// d'époques (#230).
///
/// Sur le web, la carte MapLibre est un élément HTML placé sous le canevas
/// Flutter, et les clics et glissés faits sur une surface posée dessus lui
/// parviennent aussi : la carte y voyait un toucher hors pin, qui fermait
/// l'aperçu (CAP-D2.4 R5), ou un glissé, qui la déplaçait sous le slider.
/// Ici, un intercepteur arrête ces gestes au bord de la surface, comme le
/// paquet `maplibre` le fait pour ses marqueurs. Sur Android, la carte est
/// une vue native qui ne voit que les gestes que Flutter lui laisse : rien
/// ne change.
class AuDessusDeLaCarte extends StatelessWidget {
  const AuDessusDeLaCarte({super.key, required this.child, this.web = kIsWeb});

  final Widget child;

  /// Vrai dans un navigateur ; remplaçable dans un test.
  final bool web;

  @override
  Widget build(BuildContext context) =>
      web ? PointerInterceptor(child: child) : child;
}
