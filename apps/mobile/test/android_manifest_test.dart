// Permissions de l'APK (#206) : l'app n'utilise pas la localisation
// (DEC-06) ; les bibliothèques la déclarent quand même, le manifeste de
// l'app la retire à la fusion.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final manifeste = File('android/app/src/main/AndroidManifest.xml')
      .readAsStringSync();

  for (final permission in [
    'android.permission.ACCESS_FINE_LOCATION',
    'android.permission.ACCESS_COARSE_LOCATION',
  ]) {
    test('$permission est retirée du manifeste fusionné', () {
      final retrait = RegExp(
        '<uses-permission[^>]*android:name="$permission"[^>]*'
        'tools:node="remove"',
      );
      expect(retrait.hasMatch(manifeste), isTrue);
    });
  }

  test("l'app porte son nom, pas celui du projet Flutter", () {
    expect(manifeste, contains('android:label="HistoLyon"'));
  });
}
