import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import '../../../core/icones/icone.dart';
import '../domain/catalogue_parcours.dart';

/// Diamètre du numéro d'étape.
const _tailleNumero = TOK_SPACE_XL + TOK_SPACE_XS;

/// Où commence le texte d'une rangée, après son numéro.
const retraitEtape = _tailleNumero + TOK_SPACE_MD;

/// COMP-ITEM-LISTE-ETAPE : numéro, titre du pin et époque ; un pointillé mène
/// à l'étape d'après, comme sur la carte (DEC-124).
class RangeeEtape extends StatelessWidget {
  const RangeeEtape({
    super.key,
    required this.etape,
    required this.onTap,
    this.deplie,
    this.lue = false,
    this.courante = false,
    this.suivie = false,
  });

  final Etape etape;
  final VoidCallback onTap;

  /// Annoncé par le lecteur d'écran quand la rangée ouvre un aperçu.
  final bool? deplie;
  final bool lue;
  final bool courante;

  /// Une autre étape vient dessous.
  final bool suivie;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    expanded: deplie,
    selected: courante,
    child: InkWell(
      onTap: onTap,
      hoverColor: Colors.transparent,
      highlightColor: TOK_COLOR_FOND_SECONDAIRE,
      borderRadius: BorderRadius.circular(TOK_RADIUS_MD),
      child: CustomPaint(
        painter: LienEtapes(haut: etape.position > 1, bas: suivie),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: TOK_SPACE_XXXL),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: TOK_SPACE_SM),
            child: Row(
              children: [
                NumeroEtape(etape.position, plein: lue || courante),
                const SizedBox(width: TOK_SPACE_MD),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        etape.titre,
                        style: TOK_TYPO_UI_LG.copyWith(
                          fontWeight: courante ? FontWeight.w700 : null,
                        ),
                      ),
                      Text(
                        etape.epoque,
                        style: TOK_TYPO_UI_SM.copyWith(
                          color: TOK_COLOR_TEXTE_SECONDAIRE,
                        ),
                      ),
                    ],
                  ),
                ),
                if (lue) ...[
                  const SizedBox(width: TOK_SPACE_SM),
                  const IconeApp(
                    Icone.uiCheck,
                    taille: TailleIcone.md,
                    couleur: TOK_COLOR_FONCTIONNEL_SUCCES,
                    libelle: 'Lue',
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Le pointillé entre les numéros. Il s'arrête à chaque bord de la rangée, et
/// la suivante le reprend.
class LienEtapes extends CustomPainter {
  const LienEtapes({required this.haut, required this.bas}) : _continu = false;

  /// Sans numéro au milieu : à côté de l'aperçu d'une étape.
  const LienEtapes.continu() : haut = false, bas = false, _continu = true;

  final bool _continu;

  final bool haut;
  final bool bas;

  @override
  void paint(Canvas canvas, Size size) {
    final point = Paint()..color = TOK_COLOR_PRIMARY;
    const ecart = _tailleNumero / 2 + TOK_SPACE_XS;
    void points(double depart, double fin, double pas) {
      for (var y = depart; pas > 0 ? y < fin : y > fin; y += pas) {
        canvas.drawCircle(
          Offset(_tailleNumero / 2, y),
          TOK_SPACE_XS / 4,
          point,
        );
      }
    }

    if (_continu) points(0, size.height, TOK_SPACE_XS);
    if (bas) points(size.height / 2 + ecart, size.height, TOK_SPACE_XS);
    if (haut) points(size.height / 2 - ecart, 0, -TOK_SPACE_XS);
  }

  @override
  bool shouldRepaint(LienEtapes ancien) =>
      ancien.haut != haut || ancien.bas != bas;
}

/// COMP-BADGE-NOMBRE : le numéro d'une étape, plein ou clair comme sa goutte
/// sur la carte.
class NumeroEtape extends StatelessWidget {
  const NumeroEtape(this.numero, {super.key, this.plein = true});

  final int numero;
  final bool plein;

  @override
  Widget build(BuildContext context) => Container(
    width: _tailleNumero,
    height: _tailleNumero,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: plein ? TOK_COLOR_PRIMARY : TOK_COLOR_BLANC_NARRATIF,
      shape: BoxShape.circle,
      border: Border.all(color: TOK_COLOR_PRIMARY, width: TOK_SPACE_XS / 2),
    ),
    // Le disque ne grandit pas : le chiffre non plus.
    child: Text(
      '$numero',
      textScaler: TextScaler.noScaling,
      style: TOK_TYPO_UI_MD.copyWith(
        color: plein ? TOK_COLOR_BLANC_NARRATIF : TOK_COLOR_PRIMARY_FONCE,
      ),
    ),
  );
}
