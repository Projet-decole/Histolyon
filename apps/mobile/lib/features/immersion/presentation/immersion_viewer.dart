import 'dart:async';

import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/icones/icone.dart';
import '../../../core/modele_3d/scene_3d.dart';
import '../../../core/navigation/bouton_retour.dart';

/// La consigne de geste s'efface après ce délai, ou au premier toucher.
const _dureeConsigne = Duration(seconds: 4);

/// TOK-DUR-STANDARD et TOK-CRV-EASE-OUT (MOUVEMENT.md).
const _dureeFondu = Duration(milliseconds: 250);
const _courbeFondu = Cubic(0, 0, 0.2, 1);

/// Visionneuse 3D plein écran (CAP-D8.2, ECR-PIN-CONSULTATION-3D, DEC-117).
///
/// La scène occupe tout l'écran sur le fond parchemin. Autour d'elle, le
/// strict nécessaire : le retour de l'app en haut à gauche, une consigne de
/// geste qui s'efface, et en bas le titre du modèle puis une seule ligne
/// discrète, comme l'attribution de la carte, qui crédite l'auteur et ouvre
/// la source et sa licence.
class ImmersionViewer extends StatefulWidget {
  const ImmersionViewer({
    super.key,
    required this.modelRef,
    required this.titre,
    required this.onBack,
    this.sourceRef,
    this.attribution,
    this.scale,
  });

  final Uri modelRef;
  final Uri? sourceRef;
  final String titre;
  final String? attribution;
  final VoidCallback onBack;
  final String? scale;

  @override
  State<ImmersionViewer> createState() => _ImmersionViewerState();
}

class _ImmersionViewerState extends State<ImmersionViewer> {
  bool _charge = false;
  bool _erreur = false;
  bool _consigneVue = false;
  int _tentative = 0;
  Timer? _minuteurConsigne;

  @override
  void dispose() {
    _minuteurConsigne?.cancel();
    super.dispose();
  }

  void _surCharge() {
    if (!mounted || _charge) return;
    setState(() => _charge = true);
    _minuteurConsigne ??= Timer(_dureeConsigne, _masquerConsigne);
  }

  void _surErreur() {
    if (mounted) setState(() => _erreur = true);
  }

  void _masquerConsigne() {
    if (mounted && !_consigneVue) setState(() => _consigneVue = true);
  }

  void _reessayer() => setState(() {
    _erreur = false;
    _charge = false;
    _tentative++;
  });

  Future<void> _ouvrirSource(Uri source) async {
    final ouverte = await launchUrl(source);
    if (!ouverte && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d’ouvrir la source.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduit = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: TOK_COLOR_FOND_PRINCIPAL),
        Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (_) => _masquerConsigne(),
          child: Scene3d(
            key: ValueKey(_tentative),
            modele: widget.modelRef,
            description: widget.titre,
            echelle: widget.scale,
            onCharge: _surCharge,
            onErreur: _surErreur,
          ),
        ),
        if (!_charge && !_erreur)
          Center(
            child: IgnorePointer(
              child: Text(
                'Chargement de la reconstitution…',
                style: TOK_TYPO_UI_MD.copyWith(
                  color: TOK_COLOR_TEXTE_SECONDAIRE,
                ),
              ),
            ),
          ),
        if (_erreur) Center(child: _Erreur(onReessayer: _reessayer)),
        // En haut à gauche : le retour, seul.
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(TOK_SPACE_XS),
            child: Align(
              alignment: Alignment.topLeft,
              child: IconButton(
                tooltip: 'Retour au pin',
                onPressed: widget.onBack,
                icon: const PastilleIcone(Icone.uiRetour),
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: _Legende(
            // La consigne s'affiche au-dessus du titre, centrée, le temps
            // de la première prise en main.
            consigne: AnimatedOpacity(
              opacity: _charge && !_consigneVue ? 1 : 0,
              duration: reduit ? Duration.zero : _dureeFondu,
              curve: _courbeFondu,
              child: const _Consigne(),
            ),
            titre: widget.titre,
            attribution: widget.attribution,
            sourceRef: widget.sourceRef,
            onSource: _ouvrirSource,
          ),
        ),
      ],
    );
  }
}

/// Consigne de geste, en pastille sombre comme un message système.
class _Consigne extends StatelessWidget {
  const _Consigne();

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
class _Legende extends StatelessWidget {
  const _Legende({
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

/// Échec de chargement : message sobre ; le retour reste en haut à gauche.
class _Erreur extends StatelessWidget {
  const _Erreur({required this.onReessayer});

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
