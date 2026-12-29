import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import '../domain/fiche_parcours.dart';

/// Diamètre du numéro d'étape.
const _tailleNumero = TOK_SPACE_XL + TOK_SPACE_XS;

/// COMP-ITEM-LISTE-ETAPE : numéro, titre du pin, catégorie et époque.
class RangeeEtape extends StatelessWidget {
  const RangeeEtape({
    super.key,
    required this.etape,
    required this.onTap,
    this.deplie,
  });

  final Etape etape;
  final VoidCallback onTap;

  /// Annoncé par le lecteur d'écran quand la rangée ouvre un aperçu.
  final bool? deplie;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    expanded: deplie,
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
              NumeroEtape(etape.position),
              const SizedBox(width: TOK_SPACE_MD),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(etape.titre, style: TOK_TYPO_BODY_LG),
                    Text(
                      '${etape.categorie} · ${etape.epoque}',
                      style: TOK_TYPO_UI_SM.copyWith(
                        color: TOK_COLOR_TEXTE_SECONDAIRE,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// COMP-BADGE-NOMBRE : le numéro d'une étape dans un disque terracotta.
class NumeroEtape extends StatelessWidget {
  const NumeroEtape(this.numero, {super.key});

  final int numero;

  @override
  Widget build(BuildContext context) => Container(
    width: _tailleNumero,
    height: _tailleNumero,
    alignment: Alignment.center,
    decoration: const BoxDecoration(
      color: TOK_COLOR_PRIMARY,
      shape: BoxShape.circle,
    ),
    // Le disque ne grandit pas : le chiffre non plus.
    child: Text(
      '$numero',
      textScaler: TextScaler.noScaling,
      style: TOK_TYPO_UI_MD.copyWith(color: TOK_COLOR_BLANC_NARRATIF),
    ),
  );
}
