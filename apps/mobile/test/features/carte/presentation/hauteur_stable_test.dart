import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/features/carte/presentation/hauteur_stable.dart';

void main() {
  testWidgets('attend la fin du mouvement du panneau', (tester) async {
    final hauteur = ValueNotifier<double>(600);
    addTearDown(hauteur.dispose);
    var posee = false;
    hauteurStable(hauteur).then((_) => posee = true);
    for (var h = 600.0; h >= 300; h -= 50) {
      hauteur.value = h;
      await tester.pump(const Duration(milliseconds: 16));
      expect(posee, isFalse, reason: 'encore en mouvement à $h');
    }
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(posee, isTrue);
  });
}
