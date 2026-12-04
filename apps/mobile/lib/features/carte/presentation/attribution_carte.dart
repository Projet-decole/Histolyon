import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

/// Attribution du fond de carte : licence ODbL d'OpenStreetMap et Protomaps.
const texteAttribution = '© OpenStreetMap contributors · Protomaps';

/// Attribution toujours visible sur la carte (CAP-D1.1 R7, CF4).
///
/// Un widget à nous plutôt que `SourceAttribution` du paquet `maplibre` : ce
/// dernier se replie dès que la carte bouge, et ne s'affiche que si la carte
/// est chargée ; l'attribution doit rester visible en permanence.
class AttributionCarte extends StatelessWidget {
  const AttributionCarte({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: TOK_SPACE_XS),
    child: Text(
      texteAttribution,
      style: TOK_TYPO_UI_SM.copyWith(color: TOK_COLOR_TEXTE_SECONDAIRE),
    ),
  );
}
