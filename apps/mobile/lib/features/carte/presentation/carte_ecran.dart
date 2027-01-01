import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/carte_dessinee/carte_dessinee.dart';
import '../../../core/router/route_names.dart';
import '../../../core/session/session_providers.dart';
import '../../../core/trace/position_balade.dart';
import '../domain/frise_epoques.dart';
import '../domain/parcours_sur_carte.dart';
import '../domain/pins_visibles.dart';
import 'panneau_apercu.dart';
import 'au_dessus_de_la_carte.dart';
import 'fond_carte.dart';
import 'mesure.dart';
import 'pastille_epoque.dart';
import 'slider_epoques.dart';

/// Surface S1 (D1) : carte de Lyon, slider d'époques, pins.
///
/// La carte occupe tout l'écran, sans barre de titre (maquette
/// ECR-CARTE-PRINCIPALE--nominal_charge) ; le slider d'époques (#108) et
/// l'attribution flottent par-dessus. Le toucher d'un pin ouvre son aperçu
/// en bas de l'écran, à la place du slider (CAP-D2.4) ; le retour Android le
/// referme avant de quitter la carte.
///
/// Pendant un parcours (DEC-123), [panneauParcours] prend la place du slider,
/// replié en pastille ; la carte dessine [parcours] et signale l'étape touchée
/// par [onEtape]. Les trois sont fournis par `app/`.
class CarteEcran extends ConsumerStatefulWidget {
  const CarteEcran({
    super.key,
    this.parcours,
    this.panneauParcours,
    this.onEtape,
    this.position,
  });

  final ParcoursSurCarte? parcours;
  final Widget? panneauParcours;
  final ValueChanged<int>? onEtape;

  /// Où l'on en est le long du parcours ; la carte la fait avancer.
  final ValueNotifier<PositionBalade?>? position;

  @override
  ConsumerState<CarteEcran> createState() => _CarteEcranState();
}

class _CarteEcranState extends ConsumerState<CarteEcran> {
  /// Pendant un parcours : le slider est rouvert, à la place du panneau.
  bool _sliderOuvert = false;

  /// Hauteur de ce qui couvre le bas de la carte, pour le recadrage.
  final _basOccupe = ValueNotifier<double>(0);

  @override
  void didUpdateWidget(CarteEcran ancien) {
    super.didUpdateWidget(ancien);
    // Nouvelle étape, départ ou arrêt : le panneau reprend sa place.
    if (ancien.parcours?.courante != widget.parcours?.courante) {
      _sliderOuvert = false;
    }
  }

  @override
  void dispose() {
    _basOccupe.dispose();
    super.dispose();
  }

  void _fermerApercu() => ref.read(pinCourantProvider.notifier).definir(null);

  @override
  Widget build(BuildContext context) {
    final parcours = widget.parcours;
    final pin = ref.watch(pinSelectionneProvider).value;
    final sliderOuvert = parcours != null && _sliderOuvert;
    return PopScope(
      canPop: pin == null && !sliderOuvert,
      onPopInvokedWithResult: (aQuitte, _) {
        if (aQuitte) return;
        if (pin != null) return _fermerApercu();
        setState(() => _sliderOuvert = false);
      },
      child: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(
              child: FondCarte(
                parcours: parcours,
                basOccupe: _basOccupe,
                position: widget.position,
                onEtape: (index) {
                  _fermerApercu();
                  widget.onEtape?.call(index);
                },
              ),
            ),
            Positioned.fill(
              child: SafeArea(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Mesure(
                    onTaille: (t) => _basOccupe.value = t.height,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // CF4 : visible en permanence, même sans tuiles ni
                        // époques.
                        if (parcours != null)
                          const Align(
                            alignment: Alignment.centerRight,
                            heightFactor: 1,
                            child: MentionAttribution(),
                          ),
                        Flexible(
                          // Sur le web, glisser le slider ne déplace plus la
                          // carte (#230).
                          child: AuDessusDeLaCarte(
                            child: parcours == null || sliderOuvert
                                ? _slider()
                                : widget.panneauParcours ??
                                      const SizedBox.shrink(),
                          ),
                        ),
                        if (parcours == null)
                          const Padding(
                            padding: EdgeInsets.only(bottom: TOK_SPACE_XS),
                            child: MentionAttribution(),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (parcours != null)
              Positioned(
                top: MediaQuery.paddingOf(context).top + TOK_SPACE_SM,
                right: TOK_SPACE_MD,
                left: TOK_SPACE_MD,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _pastilleEpoque(sliderOuvert),
                ),
              ),
            // L'aperçu monte par-dessus le slider (CAP-D2.4).
            Positioned.fill(
              child: PanneauApercu(
                pin: pin,
                mention:
                    parcours != null &&
                        !parcours.etapes.any((e) => e.slug == pin?.slug)
                    ? 'Ce lieu n’est pas dans votre parcours.'
                    : null,
                onFermer: _fermerApercu,
                onDeplier: (p) => context.pushNamed<void>(
                  RouteNames.pin,
                  pathParameters: {'slug': p.slug},
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _slider() => switch (ref.watch(friseProvider)) {
    AsyncData(:final value) => SliderEpoques(frise: value),
    AsyncError() => const Text('Les époques sont indisponibles.'),
    _ => const SizedBox.shrink(),
  };

  Widget _pastilleEpoque(bool ouverte) {
    final frise = ref.watch(friseProvider).value;
    if (frise == null) return const SizedBox.shrink();
    return AuDessusDeLaCarte(
      child: PastilleEpoque(
        libelle: libellePlage(frise, ref.watch(plageEpoquesSelectionProvider)),
        ouverte: ouverte,
        onTap: () => setState(() => _sliderOuvert = !_sliderOuvert),
      ),
    );
  }
}
