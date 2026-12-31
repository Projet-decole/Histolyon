import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/widgets.dart';

/// Images d'affilée sans changement à partir desquelles une hauteur est posée.
const _imagesStables = 3;

/// Au-delà, on cadre avec ce qu'on a : un doigt tient peut-être le panneau.
const _attenteMax = Duration(milliseconds: 600);

/// Attend que [hauteur] cesse de bouger : le panneau du bas se replie, ou
/// change de texte, avant que la carte ne vise la zone restée libre.
Future<void> hauteurStable(ValueListenable<double> hauteur) async {
  final horloge = Stopwatch()..start();
  var stables = 0;
  var derniere = hauteur.value;
  while (stables < _imagesStables && horloge.elapsed < _attenteMax) {
    WidgetsBinding.instance.scheduleFrame();
    await WidgetsBinding.instance.endOfFrame;
    stables = hauteur.value == derniere ? stables + 1 : 0;
    derniere = hauteur.value;
  }
}
