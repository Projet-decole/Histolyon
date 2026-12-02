import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/session/session_providers.dart';
import '../domain/frise_epoques.dart';

/// TOK-DUR-STANDARD (MOUVEMENT.md) : fondu du titre de période.
const _dureeFondu = Duration(milliseconds: 250);

/// Rayon d'une poignée et épaisseur de son cerclage (maquette
/// ECR-CARTE-PRINCIPALE--nominal_charge).
const _rayonPoignee = TOK_SPACE_MD;
const _cerclagePoignee = TOK_SPACE_XS / 2;

/// Slider d'époques en plage (CAP-D1.2, COMP-SLIDER-EPOQUE, DEC-112).
///
/// Une carte flottante au-dessus du fond de carte : titre de la période en
/// haut à gauche, rail gradué d'une marque par époque, deux poignées, puis
/// les dates et les époques de la plage. Superposées, les poignées n'en font
/// plus qu'une. Pendant le geste, seule la plage affichée suit le doigt ; à la
/// relâche, la plage partagée est mise à jour (les pins ne se rechargent qu'à
/// ce moment, R7). Le zoom de la frise (R12, R13) viendra avec #187.
class SliderEpoques extends ConsumerStatefulWidget {
  const SliderEpoques({super.key, required this.frise});

  final FriseEpoques frise;

  @override
  ConsumerState<SliderEpoques> createState() => _SliderEpoquesState();
}

class _SliderEpoquesState extends ConsumerState<SliderEpoques> {
  /// Position des poignées pendant le geste, `null` au repos.
  RangeValues? _enCours;

  /// Dernier titre affiché, gardé pendant qu'il s'estompe.
  String? _dernierTitre;

  @override
  Widget build(BuildContext context) {
    final frise = widget.frise;
    final calee = frise.indices(ref.watch(plageEpoquesSelectionProvider));
    final valeurs =
        _enCours ??
        RangeValues(calee.depuis.toDouble(), calee.jusqua.toDouble());
    final depuis = frise.caler(valeurs.start);
    final jusqua = frise.caler(valeurs.end);
    final periode = frise.periodeDe(depuis, jusqua);
    if (periode != null) _dernierTitre = periode.libelle;

    return Container(
      margin: const EdgeInsets.all(TOK_SPACE_LG),
      padding: const EdgeInsets.fromLTRB(
        TOK_SPACE_LG,
        TOK_SPACE_MD,
        TOK_SPACE_LG,
        TOK_SPACE_MD,
      ),
      decoration: BoxDecoration(
        color: TOK_COLOR_BLANC_NARRATIF,
        borderRadius: BorderRadius.circular(TOK_RADIUS_LG),
        boxShadow: const [TOK_SHADOW_MD],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AnimatedOpacity(
            opacity: periode == null ? 0 : 1,
            duration: _dureeFondu,
            child: Text(
              _dernierTitre ?? '',
              key: const Key('titre-periode'),
              style: TOK_TYPO_DISPLAY_SM.copyWith(
                color: TOK_COLOR_TEXTE_PRINCIPAL,
              ),
            ),
          ),
          if (frise.dernier > 0)
            SliderTheme(
              data: _theme(context),
              child: RangeSlider(
                min: 0,
                max: frise.dernier.toDouble(),
                divisions: frise.dernier,
                values: valeurs,
                onChanged: (v) => setState(() => _enCours = v),
                onChangeEnd: (v) {
                  final d = frise.caler(v.start);
                  final j = frise.caler(v.end);
                  ref
                      .read(plageEpoquesSelectionProvider.notifier)
                      .definir(frise.plage(d, j));
                  setState(() => _enCours = null);
                },
              ),
            ),
          Text(
            _datesPlage(frise, depuis, jusqua),
            textAlign: TextAlign.center,
            style: TOK_TYPO_UI_MD.copyWith(
              color: TOK_COLOR_TEXTE_SECONDAIRE,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            _libellePlage(frise, depuis, jusqua),
            textAlign: TextAlign.center,
            style: TOK_TYPO_UI_SM.copyWith(color: TOK_COLOR_TEXTE_TERTIAIRE),
          ),
        ],
      ),
    );
  }

  SliderThemeData _theme(BuildContext context) =>
      SliderTheme.of(context).copyWith(
        trackHeight: TOK_SPACE_XS,
        activeTrackColor: TOK_COLOR_PRIMARY_CLAIR,
        inactiveTrackColor: TOK_COLOR_FOND_TERTIAIRE,
        activeTickMarkColor: TOK_COLOR_PRIMARY_CLAIR,
        inactiveTickMarkColor: TOK_COLOR_FOND_TERTIAIRE,
        overlayColor: TOK_COLOR_PRIMARY_CLAIR.withValues(
          alpha: TOK_OPACITY_SEPARATEUR,
        ),
        rangeThumbShape: const _PoigneeCerclee(),
        rangeTickMarkShape: const _Graduation(),
        rangeTrackShape: const RoundedRectRangeSliderTrackShape(),
        showValueIndicator: ShowValueIndicator.never,
      );
}

/// Poignée orange cerclée de blanc (maquette).
class _PoigneeCerclee extends RangeSliderThumbShape {
  const _PoigneeCerclee();

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      const Size.fromRadius(_rayonPoignee);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    bool isDiscrete = false,
    bool isEnabled = false,
    bool? isOnTop,
    TextDirection? textDirection,
    required SliderThemeData sliderTheme,
    Thumb? thumb,
    bool? isPressed,
  }) {
    final canvas = context.canvas;
    canvas.drawShadow(
      Path()..addOval(Rect.fromCircle(center: center, radius: _rayonPoignee)),
      TOK_SHADOW_SM.color,
      TOK_SHADOW_SM.blurRadius / 2,
      false,
    );
    canvas.drawCircle(
      center,
      _rayonPoignee,
      Paint()..color = TOK_COLOR_BLANC_NARRATIF,
    );
    canvas.drawCircle(
      center,
      _rayonPoignee - _cerclagePoignee,
      Paint()..color = TOK_COLOR_PRIMARY_CLAIR,
    );
  }
}

/// Une marque verticale par époque sur le rail (maquette).
class _Graduation extends RangeSliderTickMarkShape {
  const _Graduation();

  @override
  Size getPreferredSize({
    required SliderThemeData sliderTheme,
    bool isEnabled = false,
  }) => const Size(TOK_SPACE_XS / 4, TOK_SPACE_MD);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required Offset startThumbCenter,
    required Offset endThumbCenter,
    bool isEnabled = false,
    required TextDirection textDirection,
  }) {
    final dansLaPlage =
        center.dx >= startThumbCenter.dx && center.dx <= endThumbCenter.dx;
    final couleur = dansLaPlage
        ? sliderTheme.activeTickMarkColor!
        : sliderTheme.inactiveTickMarkColor!;
    context.canvas.drawRect(
      Rect.fromCenter(
        center: center,
        width: TOK_SPACE_XS / 4,
        height: TOK_SPACE_MD,
      ),
      Paint()..color = couleur,
    );
  }
}

String _libellePlage(FriseEpoques frise, int depuis, int jusqua) {
  final debut = frise.epoques[depuis].libelle;
  if (depuis == jusqua) return debut;
  return '$debut – ${frise.epoques[jusqua].libelle}';
}

/// « 476 – 1492 », « 680 av. J.-C. – 476 » (années négatives = avant J.-C.).
String _datesPlage(FriseEpoques frise, int depuis, int jusqua) =>
    '${_annee(frise.epoques[depuis].borneDebut)} – '
    '${_annee(frise.epoques[jusqua].borneFin)}';

String _annee(int annee) => annee < 0 ? '${-annee} av. J.-C.' : '$annee';
