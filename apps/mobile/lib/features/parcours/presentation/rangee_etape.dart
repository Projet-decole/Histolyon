import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import '../../../core/icones/icone.dart';
import '../domain/catalogue_parcours.dart';

/// Diamètre du numéro d'étape.
const _tailleNumero = TOK_SPACE_XL + TOK_SPACE_XS;

/// COMP-ITEM-LISTE-ETAPE : numéro, titre du pin, catégorie et époque.
class RangeeEtape extends StatelessWidget {
  const RangeeEtape({
    super.key,
    required this.etape,
    required this.onTap,
    this.deplie,
    this.lue = false,
    this.courante = false,
  });

  final Etape etape;
  final VoidCallback onTap;

  /// Annoncé par le lecteur d'écran quand la rangée ouvre un aperçu.
  final bool? deplie;
  final bool lue;
  final bool courante;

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
                      '${etape.categorie} · ${etape.epoque}',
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
  );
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
