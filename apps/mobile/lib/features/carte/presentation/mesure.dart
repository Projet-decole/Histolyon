import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Mesure la hauteur naturelle de son enfant et la remonte après la mise en
/// page.
class Mesure extends SingleChildRenderObjectWidget {
  const Mesure({super.key, required this.onTaille, required super.child});

  final ValueChanged<Size> onTaille;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenduMesure(onTaille);

  @override
  void updateRenderObject(BuildContext context, RenduMesure renderObject) =>
      renderObject.onTaille = onTaille;
}

class RenduMesure extends RenderProxyBox {
  RenduMesure(this.onTaille);

  ValueChanged<Size> onTaille;
  Size? _derniere;

  @override
  void performLayout() {
    super.performLayout();
    if (size != _derniere) {
      _derniere = size;
      final taille = size;
      WidgetsBinding.instance.addPostFrameCallback((_) => onTaille(taille));
    }
  }
}
