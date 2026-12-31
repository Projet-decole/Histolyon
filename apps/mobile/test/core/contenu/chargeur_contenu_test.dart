import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/contenu/chargeur_contenu.dart';
import 'package:mobile/core/models/failure.dart';

const _json = '''
{
  "epoques": [
    {"id": "e1", "slug": "a_epoque", "libelle": "Première",
     "borne_debut": 0, "borne_fin": 1000, "ordre": 1}
  ],
  "periodes": [
    {"id": "per1", "slug": "periode_a", "libelle": "Période A", "ordre": 1,
     "epoques": ["a_epoque"]}
  ],
  "categories": [
    {"id": "c1", "slug": "anecdote", "libelle": "Anecdote", "ordre": 1}
  ],
  "sources": [
    {"id": "s1", "slug": "source-fictive", "type": "page_web",
     "reference": "Source fictive", "credit": "Crédit"}
  ],
  "pins": [
    {"id": "p1", "slug": "pin-fictif", "titre": "Pin fictif",
     "categorie": "anecdote", "epoques": ["a_epoque"],
     "sources": ["source-fictive"],
     "localisation": {"lat": 45.76, "lon": 4.83},
     "contenu_narratif": {
       "teaser": "Un teaser.", "narration": "Une narration.",
       "post_narratif": [{"type": "le_saviez_vous", "texte": "Un encart."}]}},
    {"id": "p2", "slug": "pin-sans-lieu", "titre": "Sans lieu",
     "categorie": "anecdote", "epoques": ["a_epoque"], "sources": [],
     "contenu_narratif": {"teaser": "t", "narration": "n"}}
  ]
}
''';

class _BundleFactice extends CachingAssetBundle {
  _BundleFactice(this.texte);
  final String? texte;

  @override
  Future<ByteData> load(String key) async {
    if (texte == null) throw FlutterError('asset introuvable : $key');
    final octets = utf8.encode(texte!);
    return ByteData.sublistView(Uint8List.fromList(octets));
  }
}

void main() {
  test('depuisJson lit époques, catégories, sources et pins', () {
    final contenu = ContenuEmbarque.depuisJson(_json);

    expect(contenu.epoques.single.slug, 'a_epoque');
    expect(contenu.epoques.single.borneFin, 1000);
    expect(contenu.periodes.single.libelle, 'Période A');
    expect(contenu.periodes.single.epoques, ['a_epoque']);
    expect(contenu.categories.single.libelle, 'Anecdote');
    expect(contenu.sources.single.credit, 'Crédit');
    final pin = contenu.pins.first;
    expect(pin.titre, 'Pin fictif');
    expect(pin.localisation?.lat, 45.76);
    expect(pin.teaser, 'Un teaser.');
    expect(pin.postNarratif.single.texte, 'Un encart.');
    expect(contenu.pins.last.localisation, isNull);
    expect(contenu.pins.last.postNarratif, isEmpty);
  });

  test('depuisJson lit un parcours et ses étapes (#105)', () {
    // Un instantané sans parcours reste lisible.
    expect(ContenuEmbarque.depuisJson(_json).parcours, isEmpty);

    final json = jsonDecode(_json) as Map<String, dynamic>;
    json['parcours'] = [
      {
        'id': 'par1',
        'slug': 'parcours-fictif',
        'titre': 'Parcours fictif',
        'epoques': ['a_epoque'],
        'densite': 'legere',
        'teaser_narratif': 'Un teaser.',
        'conclusion_narrative': 'Une conclusion.',
        'duree_estimee_minutes': 40,
        'etapes': [
          {'position': 1, 'pin': 'pin-fictif', 'introduction': 'Une intro.'},
          {
            'position': 2,
            'pin': 'pin-sans-lieu',
            'trace_depuis_precedente': [
              [4.83, 45.76],
              [5, 45.77],
            ],
          },
        ],
      },
    ];
    final p = ContenuEmbarque.depuisJson(jsonEncode(json)).parcours.single;

    expect(p.titre, 'Parcours fictif');
    expect(p.dureeMinutes, 40);
    expect(p.distanceMetres, isNull);
    expect(p.etapes.map((e) => e.pin), ['pin-fictif', 'pin-sans-lieu']);
    expect(p.etapes.first.introduction, 'Une intro.');
    expect(p.etapes.last.introduction, isNull);
    // Le chemin depuis l'étape précédente, en longitude puis latitude.
    expect(p.etapes.first.trace, isEmpty);
    expect(p.etapes.last.trace.map((t) => (t.lon, t.lat)), [
      (4.83, 45.76),
      (5.0, 45.77),
    ]);
  });

  test('charger lit le fichier via le bundle', () async {
    final chargeur = ChargeurContenu(bundle: _BundleFactice(_json));
    final contenu = await chargeur.charger();
    expect(contenu.pins, hasLength(2));
  });

  test('charger met le résultat en cache', () async {
    final chargeur = ChargeurContenu(bundle: _BundleFactice(_json));
    expect(await chargeur.charger(), same(await chargeur.charger()));
  });

  test('le vrai contenu embarqué se charge', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final contenu = await ChargeurContenu().charger();
    expect(contenu.pins.map((p) => p.slug), contains('cour-des-voraces'));
    expect(contenu.epoques, isNotEmpty);

    // Le parcours du MVP passe par la fontaine, celle de la vue 3D.
    final parcours = contenu.parcours.single;
    expect(
      parcours.etapes.map((e) => e.pin),
      contains('fontaine-des-jacobins'),
    );
    expect(
      contenu.pins.map((p) => p.slug),
      containsAll(parcours.etapes.map((e) => e.pin)),
    );
    // Toutes les étapes sont reliées par un chemin qui suit les rues.
    expect(parcours.etapes.first.trace, isEmpty);
    for (final e in parcours.etapes.skip(1)) {
      expect(e.trace.length, greaterThan(4), reason: e.pin);
    }
  });

  test('un fichier absent ou illisible lève ContenuIndisponible', () async {
    await expectLater(
      ChargeurContenu(bundle: _BundleFactice(null)).charger(),
      throwsA(isA<ContenuIndisponible>()),
    );
    await expectLater(
      ChargeurContenu(bundle: _BundleFactice('{pas du json')).charger(),
      throwsA(isA<ContenuIndisponible>()),
    );
  });

  test('ContenuIndisponible reste un type distinct de Failure', () {
    expect(const ContenuIndisponible('x'), isNot(isA<Failure>()));
  });
}
