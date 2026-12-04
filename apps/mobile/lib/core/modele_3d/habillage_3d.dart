import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../icones/icone.dart';

/// Habillage d'un modèle 3D en plein écran (CAP-D8.2, DEC-117), partagé par
/// la vignette agrandie de la fiche et la visionneuse ouverte par un lien.

/// La consigne de geste s'efface après ce délai, ou au premier toucher.
const dureeConsigne3d = Duration(seconds: 4);

/// TOK-DUR-STANDARD et TOK-CRV-EASE-OUT (MOUVEMENT.md).
const dureeFondu3d = Duration(milliseconds: 250);
const courbeFondu3d = Cubic(0, 0, 0.2, 1);

/// Ouvre la page de la source d'un modèle et de sa licence.
Future<void> ouvrirSourceModele(BuildContext context, Uri source) async {
  final ouverte = await launchUrl(source);
  if (!ouverte && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Impossible d’ouvrir la source.')),
    );
  }
}

/// Consigne de geste, en pastille sombre comme un message système.
class ConsigneGeste3d extends StatelessWidget {
  const ConsigneGeste3d({super.key});

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: TOK_COLOR_TEXTE_PRINCIPAL.withValues(alpha: 0.78),
      borderRadius: BorderRadius.circular(TOK_RADIUS_PILL),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: TOK_SPACE_MD,
        vertical: TOK_SPACE_SM,
      ),
      child: Text(
        'Glissez pour tourner, pincez pour approcher',
        style: TOK_TYPO_UI_SM.copyWith(color: TOK_COLOR_FOND_PRINCIPAL),
      ),
    ),
  );
}

/// Titre du modèle, puis crédit et source en une ligne discrète. Un léger
/// dégradé du fond garde le texte lisible quand le modèle passe dessous.
class LegendeModele3d extends StatelessWidget {
  const LegendeModele3d({
    super.key,
    required this.consigne,
    required this.titre,
    required this.attribution,
    required this.sourceRef,
    required this.onSource,
  });

  final Widget consigne;
  final String titre;
  final String? attribution;
  final Uri? sourceRef;
  final ValueChanged<Uri> onSource;

  @override
  Widget build(BuildContext context) {
    final credit = (attribution?.isNotEmpty ?? false) ? attribution : null;
    final source = sourceRef;
    final ligne = (credit == null && source == null)
        ? null
        : _ligneCredit(credit, source);
    return IgnorePointer(
      ignoring: source == null,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              TOK_COLOR_FOND_PRINCIPAL.withValues(alpha: 0),
              TOK_COLOR_FOND_PRINCIPAL.withValues(alpha: 0.92),
            ],
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              TOK_SPACE_LG,
              TOK_SPACE_XXL,
              TOK_SPACE_LG,
              TOK_SPACE_MD,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IgnorePointer(child: Center(child: consigne)),
                const SizedBox(height: TOK_SPACE_LG),
                Text(titre, style: TOK_TYPO_DISPLAY_SM),
                if (ligne != null) ...[
                  const SizedBox(height: TOK_SPACE_XS),
                  ligne,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Le crédit, suivi du signe de lien externe quand il ouvre la source.
  Widget _ligneCredit(String? credit, Uri? source) {
    final style = TOK_TYPO_UI_SM.copyWith(color: TOK_COLOR_TEXTE_SECONDAIRE);
    final texte = Text.rich(
      TextSpan(
        style: style,
        children: [
          TextSpan(text: credit ?? 'Source'),
          if (source != null)
            const WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Padding(
                padding: EdgeInsets.only(left: TOK_SPACE_XS),
                child: IconeApp(
                  Icone.uiLienExterne,
                  taille: TailleIcone.xs,
                  couleur: TOK_COLOR_TEXTE_SECONDAIRE,
                ),
              ),
            ),
        ],
      ),
    );
    if (source == null) return texte;
    return Semantics(
      link: true,
      label: credit == null
          ? 'Sources de la reconstitution'
          : 'Sources de la reconstitution : $credit',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onSource(source),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: TOK_SPACE_XS),
          child: texte,
        ),
      ),
    );
  }
}

/// Échec de chargement : message sobre ; le retour reste accessible.
class ErreurScene3d extends StatelessWidget {
  const ErreurScene3d({super.key, required this.onReessayer});

  final VoidCallback onReessayer;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text('Erreur de chargement', style: TOK_TYPO_UI_LG),
      const SizedBox(height: TOK_SPACE_SM),
      OutlinedButton(onPressed: onReessayer, child: const Text('Réessayer')),
    ],
  );
}
