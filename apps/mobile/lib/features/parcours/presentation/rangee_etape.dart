import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import '../../../core/icones/icone.dart';
import '../domain/fiche_parcours.dart';
import '../domain/progression.dart';

/// Diamètre du numéro d'étape.
const _tailleNumero = TOK_SPACE_XL + TOK_SPACE_XS;

/// COMP-ITEM-LISTE-ETAPE : numéro, titre du pin, catégorie et époque.
class RangeeEtape extends StatelessWidget {
  const RangeeEtape({
    super.key,
    required this.etape,
    required this.onTap,
    this.deplie,
    this.statut,
  });

  final Etape etape;
  final VoidCallback onTap;

  /// Annoncé par le lecteur d'écran quand la rangée ouvre un aperçu.
  final bool? deplie;

  /// État de l'étape dans le parcours en cours ; aucun dans la fiche.
  final StatutEtape? statut;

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
              if (statut case final statut?) ...[
                const SizedBox(width: TOK_SPACE_SM),
                _Statut(statut),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

/// Les quatre états d'une étape (CAP-D3.5 R8) : une coche verte ou un mot,
/// jamais la couleur seule.
class _Statut extends StatelessWidget {
  const _Statut(this.statut);

  final StatutEtape statut;

  @override
  Widget build(BuildContext context) => switch (statut) {
    StatutEtape.vue => const IconeApp(
      Icone.uiCheck,
      taille: TailleIcone.md,
      couleur: TOK_COLOR_FONCTIONNEL_SUCCES,
      libelle: 'Vue',
    ),
    StatutEtape.courante => _mot('En cours', TOK_COLOR_PRIMARY_FONCE),
    StatutEtape.aVenir => _mot('À venir', TOK_COLOR_TEXTE_SECONDAIRE),
    StatutEtape.sautee => _mot('Sautée', TOK_COLOR_TEXTE_SECONDAIRE),
  };

  Widget _mot(String mot, Color couleur) =>
      Text(mot, style: TOK_TYPO_UI_SM.copyWith(color: couleur));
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
