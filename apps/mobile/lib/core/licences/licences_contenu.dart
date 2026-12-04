import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Licences de ce que l'app embarque en plus des polices et des icônes
/// (enregistrées par le thème et les icônes) et des bibliothèques (que
/// Flutter liste seul) : glyphes de la carte, données OpenStreetMap, modèle
/// 3D de la fontaine. Affichées par la page des licences du profil (#209,
/// étude de faisabilité juridique).
void enregistrerLicencesContenu() {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'Noto Sans',
    ], await rootBundle.loadString('assets/glyphes/OFL.txt'));
    yield const LicenseEntryWithLineBreaks(
      ['OpenStreetMap'],
      '''
Fond de carte : © OpenStreetMap contributors, extrait Protomaps.
Les données OpenStreetMap sont disponibles sous l'Open Database License (ODbL) 1.0, https://opendatacommons.org/licenses/odbl/1-0/. Voir https://www.openstreetmap.org/copyright.''',
    );
    yield const LicenseEntryWithLineBreaks(
      ['Fontaine des Jacobins (modèle 3D)'],
      '''
« Jacobins Fountain in Lyon, France » (https://skfb.ly/Cv8P) par HoangHiepVu, sous licence Creative Commons Attribution 4.0 International (CC BY 4.0), https://creativecommons.org/licenses/by/4.0/.
Modification : texture réduite de 8192 à 2048 pixels pour l'affichage sur téléphone.''',
    );
  });
}
