import 'dart:math' as math;

import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

/// Vitesse d'écriture, en caractères par seconde : assez vive pour ne pas
/// faire attendre, assez lente pour qu'on voie la plume.
const _caracteresParSeconde = 140.0;

/// Bornes de la durée totale, quelle que soit la longueur du récit.
const _dureeMin = Duration(milliseconds: 1200);
const _dureeMax = Duration(seconds: 8);

/// Nombre de caractères qui apparaissent en fondu derrière la plume, comme
/// une encre qui sèche.
const _traine = 12;

/// Le récit d'un pin, qui s'écrit sous les yeux du lecteur (#204, CAP-D2.5).
///
/// Le texte entier est mis en page dès le départ, les lettres pas encore
/// écrites restent transparentes : rien ne bouge pendant l'écriture. Un
/// toucher affiche tout. Le lecteur d'écran lit le texte complet dès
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
  State<RecitQuiSEcrit> createState() => _RecitQuiSEcritState();
}

class _RecitQuiSEcritState extends State<RecitQuiSEcrit>
    with SingleTickerProviderStateMixin {
  late final int _total = widget.paragraphes.fold(0, (n, p) => n + p.length);

  late final AnimationController _plume = AnimationController(
    vsync: this,
    duration: Duration(
      milliseconds: (_total / _caracteresParSeconde * 1000).round().clamp(
        _dureeMin.inMilliseconds,
        _dureeMax.inMilliseconds,
      ),
    ),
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

  void _toutAfficher() {
    if (_plume.isAnimating) _plume.value = 1;
  }

  @override
  Widget build(BuildContext context) {
    final style = DefaultTextStyle.of(context).style.merge(widget.style);
    final encre = style.color ?? TOK_COLOR_TEXTE_PRINCIPAL;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _toutAfficher,
      child: Semantics(
        label: widget.paragraphes.join('\n\n'),
        excludeSemantics: true,
        child: AnimatedBuilder(
          animation: _plume,
          builder: (context, _) {
            final ecrits = (_plume.value * _total).floor();
            // Caractères déjà écrits dans chaque paragraphe : la plume
            // passe au suivant quand le précédent est fini.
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

  /// Un paragraphe dont les [visibles] premiers caractères sont écrits.
  Widget _paragraphe(String p, int visibles, TextStyle style, Color encre) {
    final n = visibles.clamp(0, p.length);
    if (n >= p.length) return Text(p, style: style);
    final traine = math.min(_traine, n);
    final net = n - traine;
    final transparent = style.copyWith(color: encre.withValues(alpha: 0));
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          if (net > 0) TextSpan(text: p.substring(0, net)),
          for (var i = 0; i < traine; i++)
            TextSpan(
              text: p[net + i],
              style: style.copyWith(
                color: encre.withValues(alpha: (traine - i) / (traine + 1)),
              ),
            ),
          TextSpan(text: p.substring(n), style: transparent),
        ],
      ),
    );
  }
}
