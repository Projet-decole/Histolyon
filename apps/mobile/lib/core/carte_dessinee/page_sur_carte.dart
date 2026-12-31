import 'dart:math' as math;

import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import '../navigation/bouton_retour.dart';

/// Part de l'écran que prend l'image d'ouverture d'un récit.
const partOuvertureRecit = 0.25;

/// Hauteur de l'image d'ouverture d'un écran, barre d'état comprise.
double hauteurOuverture(BuildContext context, double part) =>
    MediaQuery.sizeOf(context).height * part +
    MediaQuery.paddingOf(context).top;

/// Un écran qui s'ouvre sur une image bord à bord (DEC-124) : l'image, le
/// contenu qui défile avec elle, le bouton retour posé dessus, et une action
/// toujours visible en bas.
class PageSurCarte extends StatefulWidget {
  const PageSurCarte({
    super.key,
    required this.ouverture,
    required this.part,
    required this.enfants,
    this.feuille = false,
    this.retour = true,
    this.action,
  });

  /// L'image d'ouverture ; `null` si l'écran n'en a pas.
  final Widget? ouverture;

  /// Part de l'écran prise par l'image.
  final double part;
  final List<Widget> enfants;

  /// Le contenu recouvre l'image comme une feuille aux coins ronds.
  final bool feuille;
  final bool retour;
  final Widget? action;

  @override
  State<PageSurCarte> createState() => _PageSurCarteState();
}

class _PageSurCarteState extends State<PageSurCarte> {
  final _defilement = ScrollController();

  @override
  void dispose() {
    _defilement.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final haut = MediaQuery.paddingOf(context).top;
    final hauteur = widget.ouverture == null
        ? haut + (widget.retour ? TOK_SPACE_XXXL + TOK_SPACE_LG : 0)
        : hauteurOuverture(context, widget.part);
    final bande = haut + (widget.retour ? TOK_SPACE_XXXL + TOK_SPACE_SM : 0);
    final liste = ListView(
      controller: _defilement,
      // Même quand tout tient à l'écran : pendant l'écriture d'un récit, un
      // geste de défilement l'affiche en entier (DEC-121).
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      children: [
        SizedBox(
          height: hauteur,
          child: switch (widget.ouverture) {
            null => null,
            final ouverture when widget.feuille => SousLaFeuille(ouverture),
            final ouverture => ouverture,
          },
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            TOK_SPACE_LG,
            widget.feuille ? 0 : TOK_SPACE_XL,
            TOK_SPACE_LG,
            TOK_SPACE_XXL,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: widget.enfants,
          ),
        ),
      ],
    );
    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              liste,
              // Quand l'image est passée, le texte s'efface sous la barre d'état
              // et le bouton retour au lieu de courir derrière.
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: bande + TOK_SPACE_LG,
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _defilement,
                    builder: (context, enfant) {
                      final passe = _defilement.hasClients
                          ? _defilement.offset - (hauteur - bande)
                          : 0.0;
                      return Opacity(
                        opacity: (passe / TOK_SPACE_XL).clamp(0, 1),
                        child: enfant,
                      );
                    },
                    child: Column(
                      children: [
                        SizedBox(
                          height: bande,
                          child: const ColoredBox(
                            color: TOK_COLOR_FOND_PRINCIPAL,
                            child: SizedBox.expand(),
                          ),
                        ),
                        const Expanded(child: _Fondu(versLeBas: true)),
                      ],
                    ),
                  ),
                ),
              ),
              if (widget.retour) const RetourFlottant(),
              if (widget.action != null)
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: TOK_SPACE_XXL,
                  child: _Fondu(),
                ),
            ],
          ),
        ),
        if (widget.action case final action?)
          Padding(
            padding: EdgeInsets.fromLTRB(
              TOK_SPACE_LG,
              TOK_SPACE_XS,
              TOK_SPACE_LG,
              math.max(TOK_SPACE_LG, MediaQuery.paddingOf(context).bottom),
            ),
            child: SizedBox(width: double.infinity, child: action),
          ),
      ],
    );
  }
}

/// Le bouton retour à sa place, sous la barre d'état.
class RetourFlottant extends StatelessWidget {
  const RetourFlottant({super.key});

  @override
  Widget build(BuildContext context) => Positioned(
    top: MediaQuery.paddingOf(context).top + TOK_SPACE_SM,
    left: TOK_SPACE_MD,
    child: const BoutonRetour(),
  );
}

/// Une image d'ouverture et le haut de la feuille qui la recouvre.
class SousLaFeuille extends StatelessWidget {
  const SousLaFeuille(this.image, {super.key});

  final Widget image;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      // L'image s'arrête juste avant le bas : à cheval sur un pixel, elle
      // laisserait un filet sous la feuille.
      Positioned.fill(bottom: TOK_SPACE_XS / 2, child: image),
      const Align(alignment: Alignment.bottomCenter, child: BordDeFeuille()),
    ],
  );
}

/// Le haut arrondi de la feuille qui recouvre l'image d'ouverture.
class BordDeFeuille extends StatelessWidget {
  const BordDeFeuille({super.key});

  static const hauteur = TOK_RADIUS_XXXL;

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      color: TOK_COLOR_FOND_PRINCIPAL,
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(TOK_RADIUS_XXXL),
      ),
    ),
    child: SizedBox(width: double.infinity, height: hauteur),
  );
}

/// La liste s'efface au bord d'une zone fixe, au lieu d'être coupée net.
class _Fondu extends StatelessWidget {
  const _Fondu({this.versLeBas = false});

  final bool versLeBas;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: versLeBas ? Alignment.topCenter : Alignment.bottomCenter,
          end: versLeBas ? Alignment.bottomCenter : Alignment.topCenter,
          colors: [
            TOK_COLOR_FOND_PRINCIPAL,
            TOK_COLOR_FOND_PRINCIPAL.withValues(alpha: 0),
          ],
        ),
      ),
      child: const SizedBox.expand(),
    ),
  );
}
