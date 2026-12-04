import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/licences/licences_contenu.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    '#209 : glyphes, données OpenStreetMap et modèle 3D sont dans les licences',
    () async {
      enregistrerLicencesContenu();

      final paquets = <String>{};
      final textes = StringBuffer();
      await for (final l in LicenseRegistry.licenses) {
        paquets.addAll(l.packages);
        for (final p in l.paragraphs) {
          textes.writeln(p.text);
        }
      }

      expect(paquets, contains('Noto Sans'));
      expect(paquets, contains('OpenStreetMap'));
      expect(paquets, contains('Fontaine des Jacobins (modèle 3D)'));
      expect(textes.toString(), contains('Open Database License'));
      expect(textes.toString(), contains('HoangHiepVu'));
      expect(textes.toString(), contains('CC BY 4.0'));
    },
  );
}
