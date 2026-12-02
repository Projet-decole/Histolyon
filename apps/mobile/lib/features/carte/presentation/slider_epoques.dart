import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/session/session_providers.dart';
import '../domain/frise_epoques.dart';

/// TOK-DUR-STANDARD (MOUVEMENT.md) : fondu du titre de période.
const _dureeFondu = Duration(milliseconds: 250);

/// Slider d'époques en plage (CAP-D1.2, COMP-SLIDER-EPOQUE, DEC-112).
///
/// Deux poignées délimitent une plage d'époques ; superposées, elles n'en
/// font plus qu'une. Pendant le geste, seule la plage affichée suit le doigt ;
/// à la relâche, les poignées se calent et la plage partagée est mise à jour
/// (les pins ne se rechargent qu'à ce moment, R7). Le zoom de la frise
/// (R12, R13) viendra avec son propre ticket.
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
    final theme = Theme.of(context);
    final calee = frise.indices(ref.watch(plageEpoquesSelectionProvider));
    final valeurs =
        _enCours ??
        RangeValues(calee.depuis.toDouble(), calee.jusqua.toDouble());
    final depuis = frise.caler(valeurs.start);
    final jusqua = frise.caler(valeurs.end);
    final periode = frise.periodeDe(depuis, jusqua);
    if (periode != null) _dernierTitre = periode.libelle;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: TOK_SPACE_LG,
        vertical: TOK_SPACE_SM,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedOpacity(
            opacity: periode == null ? 0 : 1,
            duration: _dureeFondu,
            child: Text(
              _dernierTitre ?? '',
              key: const Key('titre-periode'),
              style: theme.textTheme.titleMedium,
            ),
          ),
          if (frise.dernier > 0)
            RangeSlider(
              min: 0,
              max: frise.dernier.toDouble(),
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
          Center(
            child: Text(
              _libellePlage(frise, depuis, jusqua),
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

String _libellePlage(FriseEpoques frise, int depuis, int jusqua) {
  final debut = frise.epoques[depuis].libelle;
  if (depuis == jusqua) return debut;
  return '$debut – ${frise.epoques[jusqua].libelle}';
}
