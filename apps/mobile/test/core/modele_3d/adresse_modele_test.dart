import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/modele_3d/adresse_modele.dart';

// Flutter web sert les assets sous `assets/` à côté de la page : l'asset
// `assets/modeles/x.glb` est à `…/assets/assets/modeles/x.glb` (#229).
void main() {
  final embarque = Uri.parse('assets/modeles/fontaine-jacobins-2k.glb');

  test("sur Android, le modèle embarqué reste l'asset", () {
    expect(
      adresseModele(embarque, web: false, page: Uri.parse('http://x/')),
      embarque,
    );
  });

  test('sur le web, le modèle embarqué est servi sous assets/assets/', () {
    expect(
      adresseModele(
        embarque,
        web: true,
        page: Uri.parse('https://projet-decole.github.io/Histolyon/'),
      ),
      Uri.parse(
        'https://projet-decole.github.io/Histolyon/assets/assets/modeles/fontaine-jacobins-2k.glb',
      ),
    );
  });

  test("sur le web, l'adresse ne dépend pas de l'écran ouvert", () {
    expect(
      adresseModele(
        embarque,
        web: true,
        page: Uri.parse(
          'http://127.0.0.1:8093/Histolyon/#/pin/fontaine-des-jacobins',
        ),
      ),
      Uri.parse(
        'http://127.0.0.1:8093/Histolyon/assets/assets/modeles/fontaine-jacobins-2k.glb',
      ),
    );
  });

  test('un modèle distant garde son adresse, sur le web aussi', () {
    final distant = Uri.parse('https://exemple.org/modele.glb');
    expect(
      adresseModele(distant, web: true, page: Uri.parse('http://x/')),
      distant,
    );
  });
}
