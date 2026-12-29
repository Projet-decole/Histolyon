import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import '../../tools/gen_contenu_embarque.dart';

void main() {
  late Directory racine;

  void ecrire(String chemin, String contenu) {
    final f = File('${racine.path}/$chemin');
    f.parent.createSync(recursive: true);
    f.writeAsStringSync(contenu);
  }

  File sortie() =>
      File('${racine.path}/apps/mobile/assets/contenu/contenu.json');

  setUp(() {
    racine = Directory.systemTemp.createTempSync('gen_contenu_test_');
    ecrire('content/epoques/b.yaml', '''
id: e2
slug: b_epoque
libelle: Seconde
borne_debut: 1000
borne_fin: 1500
ordre: 2
periode: periode_unique
''');
    ecrire('content/epoques/a.yaml', '''
id: e1
slug: a_epoque
libelle: Première
borne_debut: 0
borne_fin: 1000
ordre: 1
periode: periode_unique
''');
    ecrire('content/categories/anecdote.yaml', '''
id: c1
slug: anecdote
libelle: Anecdote
ordre: 1
''');
    ecrire('content/sources/s.yaml', '''
id: s1
slug: source-fictive
type: page_web
reference: "Source fictive"
credit: "Crédit"
''');
    ecrire('content/pins/p.yaml', '''
id: p1
slug: pin-fictif
titre: Pin fictif
categorie: anecdote
epoques: [a_epoque]
sources: [source-fictive]
localisation: {lat: 45.76, lon: 4.83}
contenu_narratif:
  teaser: Un teaser.
  narration: |
    Une narration.
  post_narratif:
    - type: le_saviez_vous
      texte: Un encart.
''');
    ecrire('content/periodes/p.yaml', '''
id: per1
slug: periode_unique
libelle: Période unique
ordre: 1
''');
    // Le contenu de démonstration ne doit jamais être embarqué.
    ecrire('content/demo/pins/demo.yaml', 'id: d1\nslug: demo\n');
  });

  tearDown(() => racine.deleteSync(recursive: true));

  test('génère un JSON trié par ordre, sans le contenu de démo', () async {
    expect(await executer([], racine: racine), 0);
    final json = jsonDecode(sortie().readAsStringSync()) as Map;

    expect((json['epoques'] as List).map((e) => (e as Map)['slug']), [
      'a_epoque',
      'b_epoque',
    ]);
    expect((json['categories'] as List), hasLength(1));
    expect((json['sources'] as List), hasLength(1));
    final pins = json['pins'] as List;
    expect(pins, hasLength(1));
    final pin = pins.single as Map;
    expect(pin['slug'], 'pin-fictif');
    expect(pin['localisation'], {'lat': 45.76, 'lon': 4.83});
    expect((pin['contenu_narratif'] as Map)['post_narratif'], [
      {'type': 'le_saviez_vous', 'texte': 'Un encart.'},
    ]);
  });

  test(
    'embarque les périodes avec la liste ordonnée de leurs époques',
    () async {
      expect(await executer([], racine: racine), 0);
      final json = jsonDecode(sortie().readAsStringSync()) as Map;

      final periodes = json['periodes'] as List;
      expect(periodes, hasLength(1));
      expect((periodes.single as Map)['slug'], 'periode_unique');
      expect((periodes.single as Map)['epoques'], ['a_epoque', 'b_epoque']);
    },
  );

  test('embarque les parcours avec leurs étapes en ordre (#105)', () async {
    ecrire('content/parcours/p.yaml', '''
id: par1
slug: parcours-fictif
titre: Parcours fictif
epoques: [a_epoque]
etapes:
  - {position: 2, pin: pin-b}
  - {position: 1, pin: pin-a}
''');
    expect(await executer([], racine: racine), 0);
    final json = jsonDecode(sortie().readAsStringSync()) as Map;

    final parcours = (json['parcours'] as List).single as Map;
    expect(parcours['slug'], 'parcours-fictif');
    expect((parcours['etapes'] as List).map((e) => (e as Map)['pin']), [
      'pin-a',
      'pin-b',
    ]);
  });

  group('découpage en périodes incohérent (DEC-112)', () {
    void epoque(String slug, int ordre, String? periode) => ecrire(
      'content/epoques/$slug.yaml',
      'id: $slug\nslug: $slug\nlibelle: $slug\nborne_debut: 0\n'
          'borne_fin: 1\nordre: $ordre\n'
          '${periode == null ? '' : 'periode: $periode\n'}',
    );
    void periode(String slug, int ordre) => ecrire(
      'content/periodes/$slug.yaml',
      'id: $slug\nslug: $slug\nlibelle: $slug\nordre: $ordre\n',
    );

    test('une époque sans période fait échouer', () async {
      epoque('c_epoque', 3, null);
      expect(await executer([], racine: racine), 1);
      expect(sortie().existsSync(), isFalse);
    });

    test('une période inconnue fait échouer', () async {
      epoque('c_epoque', 3, 'inconnue');
      expect(await executer([], racine: racine), 1);
    });

    test('les époques d’une période doivent être contiguës', () async {
      periode('p2', 2);
      epoque('c_epoque', 3, 'p2');
      epoque('d_epoque', 4, 'periode_unique');
      expect(await executer([], racine: racine), 1);
    });

    test('les périodes suivent l’ordre des époques', () async {
      periode('p0', 0);
      epoque('c_epoque', 3, 'p0');
      expect(await executer([], racine: racine), 1);
    });
  });

  test('la génération est déterministe', () async {
    await executer([], racine: racine);
    final premier = sortie().readAsStringSync();
    await executer([], racine: racine);
    expect(sortie().readAsStringSync(), premier);
  });

  test('--verifier échoue si le fichier est absent', () async {
    expect(await executer(['--verifier'], racine: racine), 1);
  });

  test('--verifier réussit quand le fichier est à jour', () async {
    await executer([], racine: racine);
    expect(await executer(['--verifier'], racine: racine), 0);
  });

  test(
    '--verifier échoue quand content/ a changé depuis la génération',
    () async {
      await executer([], racine: racine);
      ecrire('content/categories/anecdote.yaml', '''
id: c1
slug: anecdote
libelle: Anecdote modifiée
ordre: 1
''');
      expect(await executer(['--verifier'], racine: racine), 1);
      expect(await executer([], racine: racine), 0);
      expect(await executer(['--verifier'], racine: racine), 0);
    },
  );
}
