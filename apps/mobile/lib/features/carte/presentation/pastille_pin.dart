import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/icones/icone.dart';
import '../../../core/router/route_names.dart';
import '../domain/pins_visibles.dart';
import '../../../core/carte_dessinee/goutte_pin.dart';
import 'mouvement.dart';

/// Zone de toucher d'un pin : 48 points, la cible minimale recommandée.
const double taillePastille = TOK_SPACE_XXXL;

/// Un pin sur la carte (COMP-PIN) : goutte à la couleur de la provenance
/// (R4, tous éditoriaux au MVP), icône de sa catégorie (R3, repli sur
/// l'icône de lieu), nom accessible « catégorie, lieu » (R12). La pointe de
/// la goutte est en bas de la zone de toucher, sur le lieu.
///
/// États (COMP-PIN) : il apparaît en douceur, s'enfonce à l'appui, grandit
/// sur sa pointe quand il est le pin de l'aperçu ; un toucher donne un retour
/// haptique léger (TOK-HAP-LEGER).
class PastillePin extends StatefulWidget {
  const PastillePin({
    super.key,
    required this.pin,
    this.onTap,
    this.selectionne = false,
  });

  final PinCarte pin;

  /// Par défaut, ouvre la fiche du pin.
  final VoidCallback? onTap;

  /// Pin de l'aperçu ouvert.
  final bool selectionne;

  @override
  State<PastillePin> createState() => _PastillePinState();
}

class _PastillePinState extends State<PastillePin> {
  bool _enfonce = false;

  void _appui(bool enfonce) {
    if (enfonce != _enfonce) setState(() => _enfonce = enfonce);
  }

  void _toucher() {
    HapticFeedback.lightImpact(); // TOK-HAP-LEGER
    final onTap = widget.onTap;
    if (onTap != null) {
      onTap();
    } else {
      context.pushNamed(
        RouteNames.pin,
        pathParameters: {'slug': widget.pin.slug},
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pin = widget.pin;
    final echelle = (widget.selectionne ? 1.2 : 1.0) * (_enfonce ? 0.9 : 1.0);
    return Semantics(
      button: true,
      selected: widget.selectionne,
      label: '${pin.categorie}, ${pin.titre}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _appui(true),
        onTapUp: (_) => _appui(false),
        onTapCancel: () => _appui(false),
        onTap: _toucher,
        child: SizedBox.square(
          dimension: taillePastille,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: _Apparition(
              child: AnimatedScale(
                scale: echelle,
                alignment: Alignment.bottomCenter,
                duration: dureeAdaptee(context, dureeCourte),
                curve: courbeApparition,
                child: GouttePin(
                  couleur: TOK_COLOR_PIN_EDITORIAL,
                  enfant: IconeApp(
                    Icone.pourCategorie(pin.categorieSlug) ?? Icone.uiLieu,
                    taille: TailleIcone.xs,
                    couleur: TOK_COLOR_BLANC_NARRATIF,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Apparition d'un élément de la carte : il pousse depuis sa pointe, en
/// fondu (TOK-DUR-STANDARD, TOK-CRV-EASE-OUT). Rejoué seulement quand
/// l'élément entre sur la carte, pas à chaque mouvement de caméra.
class _Apparition extends StatelessWidget {
  const _Apparition({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: dureeAdaptee(context, dureeStandard),
    curve: courbeApparition,
    builder: (context, t, enfant) => Opacity(
      opacity: t,
      child: Transform.scale(
        scale: 0.6 + 0.4 * t,
        alignment: Alignment.bottomCenter,
        child: enfant,
      ),
    ),
    child: child,
  );
}
