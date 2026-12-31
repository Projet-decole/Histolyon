// Lecture minimale d'un fichier PMTiles version 3 et de ses tuiles vectorielles
// (MVT), pour `tools/gen_fond_dessine.dart`. Formats :
// github.com/protomaps/PMTiles (spec v3) et github.com/mapbox/vector-tile-spec.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Un objet d'une tuile : ses attributs et ses lignes, en unités de tuile.
typedef ObjetTuile = ({
  int type,
  Map<String, Object?> attributs,
  List<List<(int, int)>> lignes,
});

/// Types d'objets d'une tuile vectorielle.
const typePoint = 1, typeLigne = 2, typePolygone = 3;

/// Lecteur séquentiel d'octets (entiers à longueur variable de protobuf).
class Lecteur {
  Lecteur(this.octets, [this.position = 0, int? fin])
    : fin = fin ?? octets.length;

  final Uint8List octets;
  int position;
  final int fin;

  bool get reste => position < fin;

  int entier() {
    var valeur = 0;
    for (var decalage = 0; ; decalage += 7) {
      final o = octets[position++];
      valeur |= (o & 0x7f) << decalage;
      if (o < 0x80) return valeur;
    }
  }

  Lecteur bloc() {
    final longueur = entier();
    final l = Lecteur(octets, position, position + longueur);
    position += longueur;
    return l;
  }

  String texte() {
    final b = bloc();
    return utf8.decode(Uint8List.sublistView(octets, b.position, b.fin));
  }

  void sauter(int cle) {
    switch (cle & 7) {
      case 0:
        entier();
      case 1:
        position += 8;
      case 2:
        bloc();
      case 5:
        position += 4;
      default:
        throw FormatException('type protobuf inconnu : ${cle & 7}');
    }
  }
}

int _zigzag(int n) => (n >> 1) ^ -(n & 1);

/// Rang d'une tuile sur la courbe de Hilbert (identifiant PMTiles).
int identifiantTuile(int z, int x, int y) {
  var id = 0;
  for (var i = 0; i < z; i++) {
    id += 1 << (2 * i);
  }
  var (tx, ty) = (x, y);
  for (var s = (1 << z) >> 1; s > 0; s >>= 1) {
    final rx = (tx & s) > 0 ? 1 : 0;
    final ry = (ty & s) > 0 ? 1 : 0;
    id += s * s * ((3 * rx) ^ ry);
    if (ry == 0) {
      if (rx == 1) {
        tx = s - 1 - tx;
        ty = s - 1 - ty;
      }
      (tx, ty) = (ty, tx);
    }
    // Seuls les bits de poids faible comptent pour la suite.
    tx &= s - 1;
    ty &= s - 1;
  }
  return id;
}

class Pmtiles {
  Pmtiles(this.octets) {
    if (ascii.decode(octets.sublist(0, 7)) != 'PMTiles' || octets[7] != 3) {
      throw const FormatException('pas un fichier PMTiles version 3');
    }
    if (octets[97] != 2 || octets[98] != 2) {
      throw const FormatException('compression autre que gzip');
    }
  }

  final Uint8List octets;

  int _u64(int position) =>
      ByteData.sublistView(octets).getUint64(position, Endian.little);

  List<({int id, int longueur, int decalage, int suite})> _repertoire(
    int debut,
    int longueur,
  ) {
    final l = Lecteur(_degzip(debut, longueur));
    final n = l.entier();
    var id = 0;
    final ids = [for (var i = 0; i < n; i++) id += l.entier()];
    final suites = [for (var i = 0; i < n; i++) l.entier()];
    final longueurs = [for (var i = 0; i < n; i++) l.entier()];
    final decalages = <int>[];
    for (var i = 0; i < n; i++) {
      final v = l.entier();
      decalages.add(v == 0 ? decalages[i - 1] + longueurs[i - 1] : v - 1);
    }
    return [
      for (var i = 0; i < n; i++)
        (
          id: ids[i],
          suite: suites[i],
          longueur: longueurs[i],
          decalage: decalages[i],
        ),
    ];
  }

  Uint8List _degzip(int debut, int longueur) => Uint8List.fromList(
    gzip.decode(Uint8List.sublistView(octets, debut, debut + longueur)),
  );

  /// Les couches de la tuile, ou `null` si le fichier ne la contient pas.
  Map<String, ({int etendue, List<ObjetTuile> objets})>? tuile(
    int z,
    int x,
    int y,
  ) {
    final id = identifiantTuile(z, x, y);
    var (debut, longueur) = (_u64(8), _u64(16));
    for (var niveau = 0; niveau < 4; niveau++) {
      final entrees = _repertoire(debut, longueur);
      final i = entrees.lastIndexWhere((e) => e.id <= id);
      if (i < 0) return null;
      final e = entrees[i];
      if (e.suite == 0) {
        debut = _u64(40) + e.decalage;
        longueur = e.longueur;
      } else if (id < e.id + e.suite) {
        return decoderTuile(_degzip(_u64(56) + e.decalage, e.longueur));
      } else {
        return null;
      }
    }
    return null;
  }
}

/// Décode une tuile vectorielle (MVT).
Map<String, ({int etendue, List<ObjetTuile> objets})> decoderTuile(
  Uint8List octets,
) {
  final couches = <String, ({int etendue, List<ObjetTuile> objets})>{};
  final l = Lecteur(octets);
  while (l.reste) {
    final cle = l.entier();
    if (cle != 26) {
      l.sauter(cle);
      continue;
    }
    final c = l.bloc();
    var nom = '';
    var etendue = 4096;
    final cles = <String>[];
    final valeurs = <Object?>[];
    final bruts = <Lecteur>[];
    while (c.reste) {
      switch (c.entier()) {
        case 10:
          nom = c.texte();
        case 18:
          bruts.add(c.bloc());
        case 26:
          cles.add(c.texte());
        case 34:
          valeurs.add(_valeur(c.bloc()));
        case 40:
          etendue = c.entier();
        case final autre:
          c.sauter(autre);
      }
    }
    couches[nom] = (
      etendue: etendue,
      objets: [for (final b in bruts) _objet(b, cles, valeurs)],
    );
  }
  return couches;
}

/// Seuls les textes servent à l'outil ; le reste est ignoré.
Object? _valeur(Lecteur l) {
  Object? valeur;
  while (l.reste) {
    final cle = l.entier();
    if (cle == 10) {
      valeur = l.texte();
    } else {
      l.sauter(cle);
    }
  }
  return valeur;
}

ObjetTuile _objet(Lecteur l, List<String> cles, List<Object?> valeurs) {
  final attributs = <String, Object?>{};
  final lignes = <List<(int, int)>>[];
  var type = 0;
  while (l.reste) {
    switch (l.entier()) {
      case 18:
        final t = l.bloc();
        while (t.reste) {
          final cle = cles[t.entier()];
          attributs[cle] = valeurs[t.entier()];
        }
      case 24:
        type = l.entier();
      case 34:
        final g = l.bloc();
        var (x, y) = (0, 0);
        while (g.reste) {
          final commande = g.entier();
          // 7 ferme un anneau : la fermeture reste implicite.
          if (commande & 7 == 7) continue;
          for (var i = 0; i < commande >> 3; i++) {
            x += _zigzag(g.entier());
            y += _zigzag(g.entier());
            if (commande & 7 == 1) {
              lignes.add([(x, y)]);
            } else {
              lignes.last.add((x, y));
            }
          }
        }
      case final autre:
        l.sauter(autre);
    }
  }
  return (type: type, attributs: attributs, lignes: lignes);
}
