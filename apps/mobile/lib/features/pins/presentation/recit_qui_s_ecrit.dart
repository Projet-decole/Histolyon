import 'dart:math' as math;

import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

/// Plafond de la durée d'écriture, quelle que soit la longueur du récit.
const dureeMaxRecit = Duration(seconds: 6);

/// Fondu du reste du récit quand on l'affiche en entier (ébauche, #231).
const dureeRevelation = Duration(milliseconds: 250);

/// Une frappe : entre 2 et 8 lettres d'un coup. Le plus souvent en rafale,
/// toutes les 5 à 12 ms ; parfois un à-coup de 40 à 90 ms, qui casse le
/// rythme et le rend visible malgré la vitesse.
const _groupeMin = 2;
const _groupeMax = 8;
const _rafaleMin = 5;
const _rafaleMax = 12;
const _chanceACoup = 0.12;
const _aCoupMin = 40;
const _aCoupMax = 90;

/// Pauses après la ponctuation et entre paragraphes, en ms : le rythme
/// d'une main qui tape et reprend son souffle.
const _pauseVirgule = 70;
const _pausePointVirgule = 100;
const _pausePoint = 160;
const _pauseParagraphe = 220;

/// Rares hésitations au milieu d'une phrase, plus longues qu'un à-coup.
const _chanceHesitation = 0.03;
const _pauseHesitation = 120;

/// L'instant d'apparition de chaque lettre des [paragraphes] mis bout à
/// bout (#211) : par à-coups irréguliers, avec des pauses à la ponctuation.
/// Le hasard est tiré d'une graine fixée par le texte : un récit s'écrit
/// toujours de la même façon. Au-delà de [dureeMaxRecit], seules les
/// frappes accélèrent, les pauses gardent leur durée.
List<Duration> planDeFrappe(List<String> paragraphes) {
  final texte = paragraphes.join();
  final hasard = math.Random(texte.hashCode);
  final finsDeParagraphe = <int>{};
  var cumul = 0;
  for (final p in paragraphes) {
    cumul += p.length;
    finsDeParagraphe.add(cumul - 1);
  }

  int pauseApres(int j) {
    if (finsDeParagraphe.contains(j)) return _pauseParagraphe;
    return switch (texte[j]) {
      ',' => _pauseVirgule,
      ';' || ':' => _pausePointVirgule,
      '.' || '!' || '?' || '…' => _pausePoint,
      _ => 0,
    };
  }

  // Deux comptes séparés, pour ne réduire que les frappes si c'est trop
  // long : les pauses font le rythme, elles gardent leur durée.
  final frappes = <int>[];
  final pauses = <int>[];
  var tFrappes = 0, tPauses = 0, i = 0;
  while (i < texte.length) {
    tFrappes += hasard.nextDouble() < _chanceACoup
        ? _aCoupMin + hasard.nextInt(_aCoupMax - _aCoupMin + 1)
        : _rafaleMin + hasard.nextInt(_rafaleMax - _rafaleMin + 1);
    final taille = _groupeMin + hasard.nextInt(_groupeMax - _groupeMin + 1);
    var j = i;
    var pause = 0;
    // Un groupe s'arrête après une ponctuation : la pause vient là.
    while (j < texte.length && j < i + taille) {
      frappes.add(tFrappes);
      pauses.add(tPauses);
      pause = pauseApres(j);
      j++;
      if (pause > 0) break;
    }
    if (pause == 0 && hasard.nextDouble() < _chanceHesitation) {
      pause = _pauseHesitation;
    }
    tPauses += pause;
    i = j;
  }

  final max = dureeMaxRecit.inMilliseconds;
  final echelle = tFrappes + tPauses > max && tFrappes > 0
      ? math.max(0.0, (max - tPauses) / tFrappes)
      : 1.0;
  return [
    for (var k = 0; k < frappes.length; k++)
      Duration(
        milliseconds: math.min(max, (frappes[k] * echelle).round() + pauses[k]),
      ),
  ];
}

/// Le récit d'un pin, tapé sous les yeux du lecteur (#204, #211).
///
/// Le texte entier est mis en page dès le départ, les lettres pas encore
/// tapées restent transparentes : rien ne bouge pendant l'écriture. Les
/// lettres arrivent d'un coup, par petits groupes, en rafales coupées
/// d'à-coups, avec des pauses à la ponctuation. Pas de curseur : seules les
/// lettres apparaissent.
/// Un toucher affiche tout. Le lecteur d'écran lit le texte complet dès
/// l'ouverture ; en mouvement réduit (MOUVEMENT.md R4), le récit s'affiche
/// d'un coup. [onTermine] est appelé une fois le récit entièrement écrit.
class RecitQuiSEcrit extends StatefulWidget {
  const RecitQuiSEcrit({
    super.key,
    required this.paragraphes,
    required this.style,
    this.onTermine,
  });

  final List<String> paragraphes;
  final TextStyle style;
  final VoidCallback? onTermine;

  @override
  State<RecitQuiSEcrit> createState() => RecitQuiSEcritState();
}

class RecitQuiSEcritState extends State<RecitQuiSEcrit>
    with SingleTickerProviderStateMixin {
  late final List<Duration> _plan = planDeFrappe(widget.paragraphes);

  late final AnimationController _plume = AnimationController(
    vsync: this,
    duration:
        (_plan.isEmpty ? Duration.zero : _plan.last) +
        const Duration(milliseconds: 1),
  )..addStatusListener(_fin);

  bool _demarre = false;

  void _fin(AnimationStatus statut) {
    if (statut == AnimationStatus.completed) widget.onTermine?.call();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_demarre) return;
    _demarre = true;
    final reduit = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduit) {
      _plume.value = 1;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onTermine?.call();
      });
    } else {
      _plume.forward();
    }
  }

  @override
  void dispose() {
    _plume.dispose();
    super.dispose();
  }

  /// Vrai tant que le récit s'écrit (ébauche, #231).
  bool get enEcriture => _plume.isAnimating;

  void toutAfficher() {
    if (_plume.isAnimating) _plume.value = 1;
  }

  /// Lettres tapées à l'instant [t] : celles dont l'instant est passé.
  int _tapees(Duration t) {
    var bas = 0, haut = _plan.length;
    while (bas < haut) {
      final milieu = (bas + haut) >> 1;
      if (_plan[milieu] <= t) {
        bas = milieu + 1;
      } else {
        haut = milieu;
      }
    }
    return bas;
  }

  @override
  Widget build(BuildContext context) {
    final style = DefaultTextStyle.of(context).style.merge(widget.style);
    final encre = style.color ?? TOK_COLOR_TEXTE_PRINCIPAL;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: toutAfficher,
      child: Semantics(
        label: widget.paragraphes.join('\n\n'),
        excludeSemantics: true,
        child: AnimatedBuilder(
          animation: _plume,
          builder: (context, _) {
            final ecrits = _plume.value >= 1
                ? _plan.length
                : _tapees(_plume.duration! * _plume.value);
            final enfants = <Widget>[];
            var avant = 0;
            for (final p in widget.paragraphes) {
              enfants.add(
                Padding(
                  padding: const EdgeInsets.only(bottom: TOK_SPACE_LG),
                  child: _paragraphe(p, ecrits - avant, style, encre),
                ),
              );
              avant += p.length;
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: enfants,
            );
          },
        ),
      ),
    );
  }

  /// Un paragraphe dont les [visibles] premiers caractères sont tapés
  /// (négatif : il n'est pas commencé).
  Widget _paragraphe(String p, int visibles, TextStyle style, Color encre) {
    if (visibles >= p.length) return Text(p, style: style);
    final n = math.max(visibles, 0);
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          if (n > 0) TextSpan(text: p.substring(0, n)),
          TextSpan(
            text: p.substring(n),
            style: style.copyWith(color: encre.withValues(alpha: 0)),
          ),
        ],
      ),
    );
  }
}
