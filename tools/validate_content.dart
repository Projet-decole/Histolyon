// Story 5.1 (AD-7) : valide chaque fichier `content/<dossier>/*.yaml`
// contre le JSON Schema correspondant dans `content/schema/` (généré par
// tools/gen_types.dart, Story 4.2). Hook pre-commit de la Story 9.1.
//
// Usage : dart run tools/validate_content.dart
//
// Champs exemptés du `required` du schéma — jamais saisis dans le YAML
// d'un contenu éditorial, seul `id` (uuid généré côté client) reste exigé :
// - `created_at`/`updated_at` : colonnes gérées par la base (`default now()`).
// - `statut` : jamais touché par le seed (AD-6 — transitions par RPC
//   uniquement, Story 5.4), reste à sa valeur par défaut ('brouillon').
// - `provenance` : fixé par le seed lui-même ('editorial' pour tout
//   contenu de content/, Story 5.4), pas par l'auteur du YAML.
// - `retours_actifs` : vaut `true` par défaut en base, sert aux retours de la
//   communauté (second semestre).

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:yaml/yaml.dart';

const _champsExemptesDuRequired = {
  'created_at',
  'updated_at',
  'statut',
  'provenance',
  'retours_actifs',
};

/// Colonne DB (clé étrangère directe) -> nom du champ tel qu'un auteur de
/// contenu l'écrit (slug, pas uuid) — `tools/seed` (Story 5.4) résoudra le
/// slug en uuid au moment du seed. Le champ DB réel n'apparaît alors jamais
/// dans le YAML, donc exempté du required lui aussi.
const _champsReferenceParSlug = {
  'categorie_id': 'categorie',
  'periode_id': 'periode',
};

/// Champs structurels de contenu qui n'existent pas comme colonnes du
/// schéma DB (jonctions many-to-many, résolues par `tools/seed`) — une
/// liste de slugs, jamais un uuid brut.
const _champsJonctionParSlugs = {'epoques', 'sources'};

/// `medias` : liste de références vers `content/medias.yaml` (manifeste
/// bucket/slug/fichier -> licence, Story 5.2/5.3), pas une colonne DB.
const _champMedias = 'medias';

/// `localisation` : la colonne DB est `geography` (WKB en base), mais un
/// auteur de contenu écrit des coordonnées lisibles — `tools/seed`
/// convertira. Validé structurellement (objet {lat, lon} numériques),
/// pas contre le `type: string` du schéma DB.
const _champLocalisation = 'localisation';

/// `modele_3d` : la vue 3D d'un pin (CAP-D8.1, #146). En base, c'est la
/// table `modele_3d`, liée au pin ; dans le contenu embarqué du MVP, un
/// objet porté par le pin. Validé structurellement : slug, titre, chemin
/// d'un `.glb`, sources (slugs) et attribution, obligatoire parce que la
/// licence d'un modèle tiers impose de créditer son auteur.
const _champModele3d = 'modele_3d';

/// `etapes` : les étapes ordonnées d'un parcours (#105). En base, c'est la
/// table `etape`. Validées avec les pins et les époques qu'elles citent, dans
/// [_validerParcours].
const _champEtapes = 'etapes';

const _clesEtape = {
  'position',
  'pin',
  'introduction',
  'transition_depuis_precedente',
  'trace_depuis_precedente',
};

/// Écart toléré entre le bout d'un tracé et son pin : un pin est posé sur un
/// bâtiment ou au milieu d'une place, le chemin s'arrête dans la rue.
const _ecartTraceMetres = 100;

/// `content/<dossier>` -> `content/schema/<table>.schema.json`. Un dossier
/// de contenu peut ne pas exister encore — ignoré silencieusement plutôt
/// qu'une erreur.
const _dossiersDeContenu = {
  'epoques': 'epoque',
  'periodes': 'periode',
  'categories': 'categorie',
  'pins': 'pin',
  'parcours': 'parcours',
  'sources': 'source_documentaire',
};

class Violation {
  Violation(this.fichier, this.message);
  final String fichier;
  final String message;

  @override
  String toString() => '$fichier: $message';
}

int evaluerValidationContent({
  required bool contentExiste,
  required bool schemaExiste,
}) {
  if (!contentExiste) {
    stdout.writeln('tools/validate_content: content/ absent — rien à valider.');
    return 0;
  }

  if (!schemaExiste) {
    stderr.writeln(
      'tools/validate_content: content/ existe mais content/schema/ est '
      'absent (Epic 4 non terminé) — refus par prudence plutôt que faux '
      'positif.',
    );
    return 1;
  }

  final violations = <Violation>[];
  final documents = <String, Map<String, YamlMap>>{};
  for (final entry in _dossiersDeContenu.entries) {
    final dossierContenu = Directory('content/${entry.key}');
    if (!dossierContenu.existsSync()) continue;

    final fichierSchema = File('content/schema/${entry.value}.schema.json');
    if (!fichierSchema.existsSync()) {
      violations.add(
        Violation(
          dossierContenu.path,
          'content/schema/${entry.value}.schema.json introuvable — '
          'relancer `dart run tools/gen_types.dart`.',
        ),
      );
      continue;
    }

    final Map<String, dynamic> schema;
    try {
      schema =
          jsonDecode(fichierSchema.readAsStringSync()) as Map<String, dynamic>;
    } catch (e) {
      violations.add(Violation(fichierSchema.path, 'JSON invalide : $e.'));
      continue;
    }

    for (final fichier in dossierContenu.listSync()) {
      if (fichier is! File || !fichier.path.endsWith('.yaml')) continue;
      final dynamic document;
      try {
        document = loadYaml(fichier.readAsStringSync());
      } catch (e) {
        violations.add(Violation(fichier.path, 'YAML invalide : $e.'));
        continue;
      }
      violations.addAll(_validerContreSchema(fichier.path, document, schema));
      if (document is YamlMap) {
        (documents[entry.key] ??= {})[fichier.path] = document;
      }
    }
  }
  violations.addAll(_validerParcours(documents));

  if (violations.isNotEmpty) {
    stderr.writeln(
      'tools/validate_content: ${violations.length} violation(s) :\n',
    );
    for (final v in violations) {
      stderr.writeln('  - $v');
    }
    return 1;
  }

  stdout.writeln('tools/validate_content: tous les fichiers valident.');
  return 0;
}

/// Ce que le schéma ne dit pas d'un parcours éditorial : teaser et conclusion
/// présents, au moins deux étapes aux positions consécutives, des pins et des
/// époques qui existent, et des époques qui sont exactement celles des pins.
List<Violation> _validerParcours(Map<String, Map<String, YamlMap>> documents) {
  final epoquesConnues = {
    for (final e in (documents['epoques'] ?? const {}).values) e['slug'],
  };
  final epoquesParPin = {
    for (final p in (documents['pins'] ?? const {}).values)
      p['slug']: p['epoques'],
  };

  final lieuParPin = {
    for (final p in (documents['pins'] ?? const {}).values)
      p['slug']: p[_champLocalisation],
  };

  final violations = <Violation>[];
  for (final MapEntry(key: chemin, value: parcours)
      in (documents['parcours'] ?? const <String, YamlMap>{}).entries) {
    void refuser(String message) => violations.add(Violation(chemin, message));

    for (final champ in ['teaser_narratif', 'conclusion_narrative']) {
      final texte = parcours[champ];
      if (texte is! String || texte.trim().isEmpty) {
        refuser("'$champ' est obligatoire pour un parcours éditorial.");
      }
    }
    for (final champ in ['duree_estimee_minutes', 'distance_estimee_metres']) {
      final mesure = parcours[champ];
      if (mesure is int && mesure <= 0) {
        refuser("'$champ' doit être strictement positif.");
      }
    }

    final epoques = parcours['epoques'];
    if (epoques is! YamlList || epoques.isEmpty) {
      refuser('au moins une époque est attendue.');
    } else {
      for (final e in epoques.where((e) => !epoquesConnues.contains(e))) {
        refuser("époque inconnue : '$e'.");
      }
    }

    final etapes = parcours[_champEtapes];
    if (etapes is! YamlList || etapes.length < 2) {
      refuser("'$_champEtapes' : une liste d'au moins deux étapes attendue.");
      continue;
    }
    final epoquesDesPins = <Object?>{};
    for (final (i, etape) in etapes.indexed) {
      final position = i + 1;
      if (etape is! YamlMap) {
        refuser('étape $position : un objet est attendu.');
        continue;
      }
      if (etape['position'] != position) {
        refuser(
          "étape $position : 'position' vaut ${etape['position']}, les étapes "
          "s'écrivent dans l'ordre, sans trou.",
        );
      }
      for (final cle in etape.keys.where((k) => !_clesEtape.contains(k))) {
        refuser("étape $position : champ inconnu '$cle'.");
      }
      for (final champ in ['introduction', 'transition_depuis_precedente']) {
        final texte = etape[champ];
        if (etape.containsKey(champ) &&
            (texte is! String || texte.trim().isEmpty)) {
          refuser("étape $position : '$champ' doit être un texte.");
        }
      }
      if (i == 0 && etape.containsKey('transition_depuis_precedente')) {
        refuser("étape 1 : pas de transition, rien ne la précède.");
      }
      if (etape.containsKey('trace_depuis_precedente')) {
        final precedente = i == 0 ? null : etapes[i - 1];
        final defaut = i == 0
            ? 'pas de tracé, rien ne la précède.'
            : _defautTrace(
                etape['trace_depuis_precedente'],
                lieuParPin[precedente is YamlMap ? precedente['pin'] : null],
                lieuParPin[etape['pin']],
              );
        if (defaut != null) refuser('étape $position : $defaut');
      }
      final pin = etape['pin'];
      if (!epoquesParPin.containsKey(pin)) {
        refuser("étape $position : pin inconnu '$pin'.");
        continue;
      }
      if (epoquesParPin[pin] case final YamlList liste) {
        epoquesDesPins.addAll(liste);
      }
    }
    if (epoques is YamlList) {
      final manquantes = epoquesDesPins.difference(epoques.toSet());
      final enTrop = epoques.toSet().difference(epoquesDesPins);
      if (manquantes.isNotEmpty || enTrop.isNotEmpty) {
        refuser(
          'les époques doivent être celles des pins : '
          '${epoquesDesPins.join(', ')}.',
        );
      }
    }
  }
  return violations;
}

/// Ce qui ne va pas dans le tracé d'une étape, ou `null` : au moins deux
/// points `[longitude, latitude]`, du pin [depart] au pin [arrivee].
String? _defautTrace(Object? trace, Object? depart, Object? arrivee) {
  bool estPoint(Object? p) =>
      p is List && p.length == 2 && p.every((v) => v is num);
  if (trace is! List || trace.length < 2 || !trace.every(estPoint)) {
    return "'trace_depuis_precedente' : au moins deux points "
        '[longitude, latitude] attendus.';
  }
  for (final (bout, lieu) in [(trace.first, depart), (trace.last, arrivee)]) {
    if (lieu is! YamlMap) continue; // déjà refusé avec le pin
    final [lon as num, lat as num] = bout as List;
    final (latPin, lonPin) = (lieu['lat'], lieu['lon']);
    if (latPin is! num || lonPin is! num) continue;
    // Distance à plat : suffisante à l'échelle d'une rue.
    const metresParDegre = 111320;
    final dy = (lat - latPin) * metresParDegre;
    final dx =
        (lon - lonPin) * metresParDegre * math.cos(latPin * math.pi / 180);
    if (math.sqrt(dx * dx + dy * dy) > _ecartTraceMetres) {
      return "'trace_depuis_precedente' doit aller du pin précédent à "
          'celui-ci.';
    }
  }
  return null;
}

List<Violation> _validerContreSchema(
  String chemin,
  dynamic document,
  Map<String, dynamic> schema,
) {
  final violations = <Violation>[];
  if (document is! YamlMap) {
    return [Violation(chemin, 'le document racine doit être un objet.')];
  }

  final required = ((schema['required'] as List?) ?? []).cast<String>().where(
    (champ) =>
        !_champsExemptesDuRequired.contains(champ) &&
        !_champsReferenceParSlug.containsKey(champ),
  );
  for (final champ in required) {
    if (!document.containsKey(champ) || document[champ] == null) {
      violations.add(Violation(chemin, "champ requis manquant : '$champ'."));
    }
  }
  for (final entry in _champsReferenceParSlug.entries) {
    if (!((schema['required'] as List?)?.contains(entry.key) ?? false)) {
      continue;
    }
    final valeur = document[entry.value];
    if (valeur is! String || valeur.isEmpty) {
      violations.add(
        Violation(chemin, "champ requis manquant : '${entry.value}' (slug)."),
      );
    }
  }

  final properties = (schema['properties'] as Map?) ?? {};
  for (final cle in document.keys) {
    final nomChamp = cle.toString();

    if (_champsJonctionParSlugs.contains(nomChamp)) {
      final valeur = document[cle];
      if (valeur is! YamlList || valeur.any((v) => v is! String || v.isEmpty)) {
        violations.add(
          Violation(chemin, "'$nomChamp' doit être une liste de slugs."),
        );
      }
      continue;
    }

    // Propre aux parcours : ailleurs, c'est un champ inconnu.
    if (nomChamp == _champEtapes && schema['title'] == 'parcours') continue;

    if (nomChamp == _champMedias) {
      final valeur = document[cle];
      final valide =
          valeur is YamlList &&
          valeur.every(
            (v) =>
                v is YamlMap &&
                v.keys.every((k) => k == 'role' || k == 'media_slug') &&
                v['role'] is String &&
                (v['role'] as String).isNotEmpty &&
                v['media_slug'] is String &&
                (v['media_slug'] as String).isNotEmpty,
          );
      if (!valide) {
        violations.add(
          Violation(
            chemin,
            "'$_champMedias' doit être une liste de {role, media_slug}.",
          ),
        );
      }
      continue;
    }

    if (nomChamp == _champModele3d) {
      final m = document[cle];
      String? texte(String k) =>
          m is YamlMap && m[k] is String && (m[k] as String).trim().isNotEmpty
          ? m[k] as String
          : null;
      final problemes = <String>[
        if (m is! YamlMap) 'doit être un objet',
        if (m is YamlMap) ...[
          if (texte('slug') == null) 'slug manquant',
          if (texte('titre') == null) 'titre manquant',
          if (!(texte('chemin')?.toLowerCase().endsWith('.glb') ?? false))
            "chemin d'un fichier .glb attendu",
          if (texte('attribution') == null)
            "attribution manquante (la licence impose de créditer l'auteur)",
          if (m['sources'] is! YamlList ||
              (m['sources'] as YamlList).isEmpty ||
              !(m['sources'] as YamlList).every((s) => s is String))
            'sources : liste de slugs attendue',
        ],
      ];
      for (final p in problemes) {
        violations.add(Violation(chemin, "'$_champModele3d' : $p."));
      }
      continue;
    }

    if (nomChamp == _champLocalisation) {
      final valeur = document[cle];
      if (valeur is! YamlMap ||
          valeur['lat'] is! num ||
          valeur['lon'] is! num) {
        violations.add(
          Violation(
            chemin,
            "'$_champLocalisation' doit être {lat: <num>, lon: <num>}.",
          ),
        );
      } else if ((valeur['lat'] as num).abs() > 90 ||
          (valeur['lon'] as num).abs() > 180) {
        violations.add(
          Violation(
            chemin,
            "'$_champLocalisation' hors bornes : lat dans [-90, 90], lon dans "
            '[-180, 180] (lat et lon inversées ?).',
          ),
        );
      }
      continue;
    }

    if (_champsReferenceParSlug.values.contains(nomChamp)) {
      final valeur = document[cle];
      if (valeur is! String || valeur.isEmpty) {
        violations.add(Violation(chemin, "'$nomChamp' doit être un slug."));
      }
      continue;
    }

    final proprieteSchema = properties[nomChamp] as Map?;
    if (proprieteSchema == null) {
      violations.add(
        Violation(chemin, "champ inconnu du schéma : '$nomChamp'."),
      );
      continue;
    }
    final valeur = document[cle];
    if (valeur == null) continue;

    final typeAttendu = proprieteSchema['type'] as String?;
    if (typeAttendu != null && !_typeCorrespond(valeur, typeAttendu)) {
      violations.add(
        Violation(
          chemin,
          "'$nomChamp' devrait être de type $typeAttendu, "
          'trouvé ${valeur.runtimeType}.',
        ),
      );
    }

    final enumAttendu = (proprieteSchema['enum'] as List?)?.cast<String>();
    if (enumAttendu != null && !enumAttendu.contains(valeur.toString())) {
      violations.add(
        Violation(
          chemin,
          "'$nomChamp' = '$valeur' hors de l'enum $enumAttendu.",
        ),
      );
    }

    if (proprieteSchema['format'] == 'uuid' && !_estUuid(valeur.toString())) {
      violations.add(
        Violation(chemin, "'$nomChamp' = '$valeur' n'est pas un uuid."),
      );
    }
  }

  return violations;
}

bool _typeCorrespond(dynamic valeur, String typeAttendu) {
  return switch (typeAttendu) {
    'string' => valeur is String,
    'integer' => valeur is int,
    'number' => valeur is num,
    'boolean' => valeur is bool,
    'object' => valeur is Map,
    'array' => valeur is List,
    _ => true,
  };
}

final _regexUuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  caseSensitive: false,
);

bool _estUuid(String valeur) => _regexUuid.hasMatch(valeur);

void main() {
  exitCode = evaluerValidationContent(
    contentExiste: Directory('content').existsSync(),
    schemaExiste: Directory('content/schema').existsSync(),
  );
}
