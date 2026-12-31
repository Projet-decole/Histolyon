import 'dart:io';

import 'package:test/test.dart';

import '../../tools/validate_content.dart';

void main() {
  test('content/ absent -> rien à valider (0)', () {
    expect(
      evaluerValidationContent(contentExiste: false, schemaExiste: false),
      0,
    );
  });

  test('content/ existe sans content/schema/ -> refus (1)', () {
    expect(
      evaluerValidationContent(contentExiste: true, schemaExiste: false),
      1,
    );
  });

  group('validation réelle contre le schéma (Story 5.1)', () {
    late Directory tempDir;
    late Directory cwdOrigine;

    setUp(() {
      cwdOrigine = Directory.current;
      tempDir = Directory.systemTemp.createTempSync('validate_content_test_');
      Directory('${tempDir.path}/content/categories')
          .createSync(recursive: true);
      Directory('${tempDir.path}/content/schema').createSync(recursive: true);
      File('${tempDir.path}/content/schema/categorie.schema.json')
          .writeAsStringSync('''
{
  "required": ["id", "slug", "libelle", "ordre", "created_at"],
  "properties": {
    "id": {"type": "string", "format": "uuid"},
    "slug": {"type": "string"},
    "libelle": {"type": "string"},
    "description": {"type": "string"},
    "ordre": {"type": "integer"}
  }
}
''');
      Directory.current = tempDir;
    });

    tearDown(() {
      Directory.current = cwdOrigine;
      tempDir.deleteSync(recursive: true);
    });

    test('un fichier conforme valide (0)', () {
      File('${tempDir.path}/content/categories/ok.yaml').writeAsStringSync('''
id: 9df72f8d-a04a-4dc6-a2e4-b32fbb935d5e
slug: classique
libelle: Classique
ordre: 1
''');
      expect(
        evaluerValidationContent(contentExiste: true, schemaExiste: true),
        0,
      );
    });

    test('champ requis manquant -> refus (1)', () {
      File('${tempDir.path}/content/categories/incomplet.yaml')
          .writeAsStringSync('''
id: 9df72f8d-a04a-4dc6-a2e4-b32fbb935d5e
slug: classique
''');
      expect(
        evaluerValidationContent(contentExiste: true, schemaExiste: true),
        1,
      );
    });

    test('id qui n\'est pas un uuid -> refus (1)', () {
      File('${tempDir.path}/content/categories/mauvais-id.yaml')
          .writeAsStringSync('''
id: pas-un-uuid
slug: classique
libelle: Classique
ordre: 1
''');
      expect(
        evaluerValidationContent(contentExiste: true, schemaExiste: true),
        1,
      );
    });

    test('champ inconnu du schéma -> refus (1)', () {
      File('${tempDir.path}/content/categories/champ-en-trop.yaml')
          .writeAsStringSync('''
id: 9df72f8d-a04a-4dc6-a2e4-b32fbb935d5e
slug: classique
libelle: Classique
ordre: 1
un_champ_qui_nexiste_pas: 42
''');
      expect(
        evaluerValidationContent(contentExiste: true, schemaExiste: true),
        1,
      );
    });

    test('created_at absent du YAML ne compte pas comme requis manquant', () {
      File('${tempDir.path}/content/categories/sans-created-at.yaml')
          .writeAsStringSync('''
id: 9df72f8d-a04a-4dc6-a2e4-b32fbb935d5e
slug: classique
libelle: Classique
ordre: 1
''');
      expect(
        evaluerValidationContent(contentExiste: true, schemaExiste: true),
        0,
      );
    });
  });

  group('pin : références par slug, jonctions, localisation, médias', () {
    late Directory tempDir;
    late Directory cwdOrigine;

    setUp(() {
      cwdOrigine = Directory.current;
      tempDir = Directory.systemTemp.createTempSync('validate_content_test_');
      Directory('${tempDir.path}/content/pins').createSync(recursive: true);
      Directory('${tempDir.path}/content/schema').createSync(recursive: true);
      File('${tempDir.path}/content/schema/pin.schema.json')
          .writeAsStringSync('''
{
  "required": ["id", "slug", "titre", "provenance", "categorie_id", "contenu_narratif", "statut", "created_at", "updated_at"],
  "properties": {
    "id": {"type": "string", "format": "uuid"},
    "slug": {"type": "string"},
    "titre": {"type": "string"},
    "provenance": {"type": "string", "enum": ["editorial", "communautaire"]},
    "categorie_id": {"type": "string", "format": "uuid"},
    "contenu_narratif": {"format": "jsonb"},
    "statut": {"type": "string", "enum": ["brouillon", "en_revue", "valide", "publie", "retire"]},
    "localisation": {"type": "string", "format": "public.geography(Point,4326)"},
    "created_at": {"type": "string"},
    "updated_at": {"type": "string"}
  }
}
''');
      Directory.current = tempDir;
    });

    tearDown(() {
      Directory.current = cwdOrigine;
      tempDir.deleteSync(recursive: true);
    });

    test(
      'pin complet (categorie/epoques/sources/localisation/medias) valide (0)',
      () {
        File('${tempDir.path}/content/pins/ok.yaml').writeAsStringSync('''
id: 969de5f0-ae71-4869-ac48-fbff8134d677
slug: demo
titre: Demo
categorie: anecdote
epoques: [moyen_age, aujourd_hui]
sources: [demo-archive-fictive]
localisation:
  lat: 45.76
  lon: 4.83
contenu_narratif:
  teaser: t
  narration: n
medias:
  - role: narration_audio
    media_slug: demo-narration
''');
        expect(
          evaluerValidationContent(contentExiste: true, schemaExiste: true),
          0,
        );
      },
    );

    test('categorie manquante -> refus (1)', () {
      File('${tempDir.path}/content/pins/sans-categorie.yaml')
          .writeAsStringSync('''
id: 969de5f0-ae71-4869-ac48-fbff8134d677
slug: demo
titre: Demo
contenu_narratif:
  teaser: t
''');
      expect(
        evaluerValidationContent(contentExiste: true, schemaExiste: true),
        1,
      );
    });

    String pinAvecModele(String modele) =>
        '''
id: 969de5f0-ae71-4869-ac48-fbff8134d677
slug: demo
titre: Demo
categorie: anecdote
contenu_narratif:
  teaser: t
modele_3d:
$modele
''';

    test('modele_3d complet (#146) valide (0)', () {
      File('${tempDir.path}/content/pins/modele.yaml').writeAsStringSync(
        pinAvecModele('''
  slug: fontaine
  titre: La fontaine
  chemin: assets/modeles/fontaine.glb
  attribution: "Auteur, CC BY 4.0"
  sources: [une-source]'''),
      );
      expect(
        evaluerValidationContent(contentExiste: true, schemaExiste: true),
        0,
      );
    });

    test('modele_3d sans attribution -> refus (1) : la licence CC BY '
        "l'exige", () {
      File('${tempDir.path}/content/pins/modele.yaml').writeAsStringSync(
        pinAvecModele('''
  slug: fontaine
  titre: La fontaine
  chemin: assets/modeles/fontaine.glb
  sources: [une-source]'''),
      );
      expect(
        evaluerValidationContent(contentExiste: true, schemaExiste: true),
        1,
      );
    });

    test("modele_3d dont le chemin n'est pas un .glb -> refus (1)", () {
      File('${tempDir.path}/content/pins/modele.yaml').writeAsStringSync(
        pinAvecModele('''
  slug: fontaine
  titre: La fontaine
  chemin: assets/modeles/fontaine
  attribution: "Auteur, CC BY 4.0"
  sources: [une-source]'''),
      );
      expect(
        evaluerValidationContent(contentExiste: true, schemaExiste: true),
        1,
      );
    });

    test('localisation mal formée -> refus (1)', () {
      File('${tempDir.path}/content/pins/mauvaise-localisation.yaml')
          .writeAsStringSync('''
id: 969de5f0-ae71-4869-ac48-fbff8134d677
slug: demo
titre: Demo
categorie: anecdote
contenu_narratif:
  teaser: t
localisation: "45.76,4.83"
''');
      expect(
        evaluerValidationContent(contentExiste: true, schemaExiste: true),
        1,
      );
    });

    test('localisation hors bornes (lat/lon inversées) -> refus (1)', () {
      File('${tempDir.path}/content/pins/hors-bornes.yaml')
          .writeAsStringSync('''
id: 969de5f0-ae71-4869-ac48-fbff8134d677
slug: demo
titre: Demo
categorie: anecdote
contenu_narratif:
  teaser: t
localisation:
  lat: 4.83
  lon: 245.76
''');
      expect(
        evaluerValidationContent(contentExiste: true, schemaExiste: true),
        1,
      );
    });

    test('epoques qui ne sont pas une liste de slugs -> refus (1)', () {
      File('${tempDir.path}/content/pins/mauvaises-epoques.yaml')
          .writeAsStringSync('''
id: 969de5f0-ae71-4869-ac48-fbff8134d677
slug: demo
titre: Demo
categorie: anecdote
contenu_narratif:
  teaser: t
epoques: moyen_age
''');
      expect(
        evaluerValidationContent(contentExiste: true, schemaExiste: true),
        1,
      );
    });

    test('medias mal formés (media_slug manquant) -> refus (1)', () {
      File('${tempDir.path}/content/pins/mauvais-medias.yaml')
          .writeAsStringSync('''
id: 969de5f0-ae71-4869-ac48-fbff8134d677
slug: demo
titre: Demo
categorie: anecdote
contenu_narratif:
  teaser: t
medias:
  - role: narration_audio
''');
      expect(
        evaluerValidationContent(contentExiste: true, schemaExiste: true),
        1,
      );
    });

    test('medias avec une clé inconnue -> refus (1)', () {
      File('${tempDir.path}/content/pins/medias-cle-inconnue.yaml')
          .writeAsStringSync('''
id: 969de5f0-ae71-4869-ac48-fbff8134d677
slug: demo
titre: Demo
categorie: anecdote
contenu_narratif:
  teaser: t
medias:
  - role: narration_audio
    media_slug: demo-narration
    licence_bricolee_a_la_main: CC-BY
''');
      expect(
        evaluerValidationContent(contentExiste: true, schemaExiste: true),
        1,
      );
    });

    test('YAML invalide -> refus (1), sans planter le run', () {
      File('${tempDir.path}/content/pins/yaml-invalide.yaml')
          .writeAsStringSync('titre: ["liste ouverte jamais refermée');
      expect(
        evaluerValidationContent(contentExiste: true, schemaExiste: true),
        1,
      );
    });
  });

  group('époque : période par slug (DEC-112)', () {
    late Directory tempDir;
    late Directory cwdOrigine;

    setUp(() {
      cwdOrigine = Directory.current;
      tempDir = Directory.systemTemp.createTempSync('validate_content_test_');
      Directory('${tempDir.path}/content/epoques').createSync(recursive: true);
      Directory('${tempDir.path}/content/schema').createSync(recursive: true);
      File('${tempDir.path}/content/schema/epoque.schema.json')
          .writeAsStringSync('''
{
  "required": ["id", "slug", "libelle", "borne_debut", "borne_fin", "ordre", "created_at"],
  "properties": {
    "id": {"type": "string", "format": "uuid"},
    "slug": {"type": "string"},
    "libelle": {"type": "string"},
    "borne_debut": {"type": "integer"},
    "borne_fin": {"type": "integer"},
    "ordre": {"type": "integer"},
    "created_at": {"type": "string"},
    "periode_id": {"type": "string", "format": "uuid"}
  }
}
''');
      Directory.current = tempDir;
    });

    tearDown(() {
      Directory.current = cwdOrigine;
      tempDir.deleteSync(recursive: true);
    });

    void epoque(String periode) =>
        File('${tempDir.path}/content/epoques/e.yaml').writeAsStringSync('''
id: 969de5f0-ae71-4869-ac48-fbff8134d677
slug: e
libelle: E
borne_debut: 0
borne_fin: 1
ordre: 1
periode: $periode
''');

    test('une époque nomme sa période par son slug (0)', () {
      epoque('moyen_age');
      expect(
        evaluerValidationContent(contentExiste: true, schemaExiste: true),
        0,
      );
    });

    test('une période qui n’est pas un slug -> refus (1)', () {
      epoque('3');
      File('${tempDir.path}/content/epoques/e.yaml').writeAsStringSync(
        File('${tempDir.path}/content/epoques/e.yaml')
            .readAsStringSync()
            .replaceFirst('periode: 3', 'periode: [a]'),
      );
      expect(
        evaluerValidationContent(contentExiste: true, schemaExiste: true),
        1,
      );
    });
  });

  group('parcours : époques, étapes et pins (#105)', () {
    late Directory tempDir;
    late Directory cwdOrigine;

    void ecrire(String chemin, String texte) =>
        File('${tempDir.path}/content/$chemin')
          ..parent.createSync(recursive: true)
          ..writeAsStringSync(texte);

    setUp(() {
      cwdOrigine = Directory.current;
      final schema = File('content/schema/parcours.schema.json')
          .readAsStringSync();
      tempDir = Directory.systemTemp.createTempSync('validate_content_test_');
      // Le vrai schéma : le format testé est celui que la base attend.
      ecrire('schema/parcours.schema.json', schema);
      ecrire(
        'schema/pin.schema.json',
        '{"required": [], "properties": '
            '{"slug": {"type": "string"}}}',
      );
      ecrire(
        'schema/epoque.schema.json',
        '{"required": [], "properties": '
            '{"slug": {"type": "string"}}}',
      );
      for (final e in ['epoque_a', 'epoque_b']) {
        ecrire('epoques/$e.yaml', 'slug: $e\n');
      }
      ecrire('pins/un.yaml', 'slug: pin-un\nepoques: [epoque_a]\n');
      ecrire('pins/deux.yaml', 'slug: pin-deux\nepoques: [epoque_b]\n');
      Directory.current = tempDir;
    });

    tearDown(() {
      Directory.current = cwdOrigine;
      tempDir.deleteSync(recursive: true);
    });

    const deuxEtapes = '''
  - position: 1
    pin: pin-un
    introduction: Une introduction.
  - position: 2
    pin: pin-deux
    transition_depuis_precedente: Une transition.''';

    int valider({
      String etapes = deuxEtapes,
      String epoques = '[epoque_a, epoque_b]',
      String recits =
          'teaser_narratif: Un teaser.\n'
          'conclusion_narrative: Une conclusion.',
      String mesures = 'duree_estimee_minutes: 40',
    }) {
      ecrire('parcours/p.yaml', '''
id: 969de5f0-ae71-4869-ac48-fbff8134d677
slug: demo
titre: Demo
densite: legere
$recits
$mesures
epoques: $epoques
etapes:
$etapes
''');
      return evaluerValidationContent(contentExiste: true, schemaExiste: true);
    }

    test('un parcours complet valide (0)', () => expect(valider(), 0));

    test('un pin inexistant -> refus (1)', () {
      expect(valider(etapes: deuxEtapes.replaceAll('pin-deux', 'absent')), 1);
    });

    test('une seule étape -> refus (1)', () {
      expect(
        valider(
          etapes: '  - position: 1\n    pin: pin-un',
          epoques: '[epoque_a]',
        ),
        1,
      );
    });

    test('des étapes absentes ou mal formées -> refus (1)', () {
      expect(valider(etapes: '  pin: pin-un'), 1);
      expect(valider(etapes: '  - pin-un\n  - pin-deux'), 1);
    });

    test('des positions trouées ou en double -> refus (1)', () {
      for (final position in ['1', '3']) {
        expect(
          valider(
            etapes: deuxEtapes.replaceAll('position: 2', 'position: $position'),
          ),
          1,
          reason: 'position $position',
        );
      }
    });

    test('une clé d’étape inconnue -> refus (1)', () {
      expect(valider(etapes: '$deuxEtapes\n    note_personnelle: Non.'), 1);
    });

    test('une transition sur la première étape -> refus (1)', () {
      expect(
        valider(
          etapes: deuxEtapes.replaceAll(
            'introduction:',
            'transition_depuis_precedente:',
          ),
        ),
        1,
      );
    });

    group('tracé depuis l’étape précédente (DEC-123)', () {
      String avecTrace(String trace) =>
          '$deuxEtapes\n    trace_depuis_precedente: $trace';

      setUp(() {
        ecrire('pins/un.yaml', '''
slug: pin-un
epoques: [epoque_a]
localisation: {lat: 45.7600, lon: 4.8300}
''');
        ecrire('pins/deux.yaml', '''
slug: pin-deux
epoques: [epoque_b]
localisation: {lat: 45.7650, lon: 4.8350}
''');
      });

      test('relie les deux pins -> valide (0)', () {
        expect(
          valider(
            etapes: avecTrace(
              '[[4.8301, 45.7601], [4.832, 45.763], [4.8349, 45.7650]]',
            ),
          ),
          0,
        );
      });

      test('mal formé, trop court ou loin des pins -> refus (1)', () {
        for (final trace in [
          'non',
          '[]',
          '[[4.8300, 45.7600]]',
          '[[4.8300, 45.7600], [4.8350]]',
          '[[4.8300, 45.7600], [4.8350, loin]]',
          // Latitude et longitude inversées.
          '[[45.7600, 4.8300], [45.7650, 4.8350]]',
          // À l'envers.
          '[[4.8350, 45.7650], [4.8300, 45.7600]]',
        ]) {
          expect(valider(etapes: avecTrace(trace)), 1, reason: trace);
        }
      });

      test('sur la première étape -> refus (1)', () {
        expect(
          valider(
            etapes: deuxEtapes.replaceAll(
              'introduction: Une introduction.',
              'trace_depuis_precedente: [[4.83, 45.76], [4.83, 45.76]]',
            ),
          ),
          1,
        );
      });
    });

    test('une époque inconnue ou une liste vide -> refus (1)', () {
      expect(valider(epoques: '[epoque_a, epoque_b, absente]'), 1);
      expect(valider(epoques: '[]'), 1);
    });

    test('les époques sont celles des pins -> sinon refus (1)', () {
      expect(valider(epoques: '[epoque_a]'), 1);
      expect(valider(etapes: deuxEtapes.replaceAll('pin-deux', 'pin-un')), 1);
    });

    test('teaser et conclusion sont obligatoires -> sinon refus (1)', () {
      expect(valider(recits: 'teaser_narratif: Un teaser.'), 1);
      expect(valider(recits: 'conclusion_narrative: Une conclusion.'), 1);
    });

    test('durée et distance sont strictement positives', () {
      expect(valider(mesures: 'duree_estimee_minutes: 0'), 1);
      expect(valider(mesures: 'distance_estimee_metres: -5'), 1);
    });
  });
}
