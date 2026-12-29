// Génère l'instantané de contenu embarqué dans l'app (DEC-04) depuis
// `content/` : époques, périodes, catégories, sources, pins et
// parcours éditoriaux. `content/demo/` n'est jamais embarqué.
//
// Usage :
//   dart run tools/gen_contenu_embarque.dart             écrit le fichier
//   dart run tools/gen_contenu_embarque.dart --verifier  échoue (code 1) s'il
//                                                        n'est plus à jour (CI)
//
// Le contenu doit déjà être valide : `dart run tools/validate_content.dart`.

import 'dart:convert';
import 'dart:io';

import 'package:yaml/yaml.dart';

const cheminSortie = 'apps/mobile/assets/contenu/contenu.json';

/// Dossiers de `content/` embarqués, dans l'ordre de leurs clés JSON.
const _dossiers = {
  'epoques': 'epoques',
  'periodes': 'periodes',
  'categories': 'categories',
  'sources': 'sources',
  'pins': 'pins',
  'parcours': 'parcours',
};

Future<void> main(List<String> args) async {
  exitCode = await executer(args);
}

/// Écrit le fichier embarqué, ou le vérifie avec `--verifier`.
/// `racine` : racine du dépôt (le répertoire courant par défaut).
Future<int> executer(List<String> args, {Directory? racine}) async {
  final base = racine?.path ?? Directory.current.path;
  final dossierContenu = Directory('$base/content');
  final incoherences = _verifierPeriodes(dossierContenu);
  if (incoherences.isNotEmpty) {
    for (final i in incoherences) {
      stderr.writeln('tools/gen_contenu_embarque : $i');
    }
    return 1;
  }
  final contenu = _genererJson(dossierContenu);
  final fichier = File('$base/$cheminSortie');

  if (args.contains('--verifier')) {
    final aJour = fichier.existsSync() && fichier.readAsStringSync() == contenu;
    if (!aJour) {
      stderr.writeln(
        'tools/gen_contenu_embarque : $cheminSortie n\'est pas à jour — '
        'lancer dart run tools/gen_contenu_embarque.dart et committer le '
        'résultat.',
      );
      return 1;
    }
    stdout.writeln('tools/gen_contenu_embarque : $cheminSortie à jour.');
    return 0;
  }

  fichier.parent.createSync(recursive: true);
  fichier.writeAsStringSync(contenu);
  stdout.writeln('tools/gen_contenu_embarque : $cheminSortie écrit.');
  return 0;
}

String _genererJson(Directory content) {
  final sortie = <String, Object?>{
    '_genere': 'dart run tools/gen_contenu_embarque.dart — ne pas éditer',
  };
  for (final entree in _dossiers.entries) {
    sortie[entree.key] = _lireDossier(
      Directory('${content.path}/${entree.value}'),
    );
  }
  // Chaque époque nomme sa période ; l'app reçoit aussi, pour chaque
  // période, la liste ordonnée de ses époques.
  final epoques = sortie['epoques']! as List<Map<String, Object?>>;
  for (final p in sortie['periodes']! as List<Map<String, Object?>>) {
    p['epoques'] = [
      for (final e in epoques)
        if (e['periode'] == p['slug']) e['slug'],
    ];
  }
  // Les étapes d'un parcours, dans l'ordre de leur position.
  for (final p in sortie['parcours']! as List<Map<String, Object?>>) {
    (p['etapes']! as List).sort(
      (a, b) => ((a as Map)['position'] as int).compareTo(
        (b as Map)['position'] as int,
      ),
    );
  }
  return '${const JsonEncoder.withIndent('  ').convert(sortie)}\n';
}

/// Découpage en périodes (DEC-112) : chaque époque nomme une période connue
/// (`periode`), les époques d'une période sont contiguës dans l'ordre du
/// slider, et les périodes se suivent dans ce même ordre. Renvoie les
/// incohérences, vide si tout va bien.
List<String> _verifierPeriodes(Directory content) {
  final epoques = _lireDossier(Directory('${content.path}/epoques'));
  final ordres = {
    for (final p in _lireDossier(Directory('${content.path}/periodes')))
      '${p['slug']}': (p['ordre'] as int?) ?? 0,
  };
  final incoherences = <String>[];
  final suite = <String>[];
  for (final e in epoques) {
    final periode = e['periode'];
    if (periode == null) {
      incoherences.add("époque '${e['slug']}' sans période.");
    } else if (!ordres.containsKey('$periode')) {
      incoherences.add("époque '${e['slug']}' : période inconnue '$periode'.");
    } else if (suite.isEmpty || suite.last != '$periode') {
      suite.add('$periode');
    }
  }
  if (incoherences.isNotEmpty) return incoherences;
  if (suite.toSet().length != suite.length) {
    incoherences.add(
      'les époques d\'une période ne sont pas contiguës (${suite.join(', ')}).',
    );
  }
  final triee = [...suite]..sort((a, b) => ordres[a]!.compareTo(ordres[b]!));
  if (incoherences.isEmpty && triee.join(',') != suite.join(',')) {
    incoherences.add(
      "l'ordre des périodes ne suit pas celui des époques "
      '(${suite.join(', ')}).',
    );
  }
  return incoherences;
}

/// Les YAML d'un dossier, triés par `ordre` puis par `slug` (déterministe).
List<Map<String, Object?>> _lireDossier(Directory dossier) {
  if (!dossier.existsSync()) return const [];
  final elements = dossier
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.yaml'))
      .map((f) => _enDart(loadYaml(f.readAsStringSync())))
      .cast<Map<String, Object?>>()
      .toList();
  elements.sort((a, b) {
    final ordre = ((a['ordre'] as int?) ?? 0).compareTo(
      (b['ordre'] as int?) ?? 0,
    );
    return ordre != 0 ? ordre : '${a['slug']}'.compareTo('${b['slug']}');
  });
  return elements;
}

/// Convertit les `YamlMap`/`YamlList` en `Map`/`List` Dart ordinaires.
Object? _enDart(Object? v) => switch (v) {
  YamlMap() => {for (final e in v.entries) '${e.key}': _enDart(e.value)},
  YamlList() => [for (final e in v) _enDart(e)],
  _ => v,
};
