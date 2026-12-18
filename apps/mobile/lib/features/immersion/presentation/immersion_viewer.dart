import 'dart:async';

import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../../../core/icones/icone.dart';
import '../../../core/modele_3d/au_dessus_de_la_scene.dart';
import '../../../core/modele_3d/habillage_3d.dart';
import '../../../core/modele_3d/scene_3d.dart';
import '../../../core/navigation/bouton_retour.dart';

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
    this.web = kIsWeb,
  });

  /// Vrai dans un navigateur ; remplaçable dans un test.
  final bool web;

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
    _minuteurConsigne ??= Timer(dureeConsigne3d, _masquerConsigne);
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
        if (_erreur) Center(child: ErreurScene3d(onReessayer: _reessayer)),
        // En haut à gauche : le retour, seul.
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(TOK_SPACE_XS),
            child: Align(
              alignment: Alignment.topLeft,
              // Sur le web, la visionneuse est un élément HTML qui
              // prendrait ce toucher (#229).
              child: AuDessusDeLaScene(
                web: widget.web,
                child: IconButton(
                  tooltip: 'Retour au pin',
                  onPressed: widget.onBack,
                  icon: const PastilleIcone(Icone.uiRetour),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: AuDessusDeLaScene(
            web: widget.web,
            child: LegendeModele3d(
              // La consigne s'affiche au-dessus du titre, centrée, le temps
              // de la première prise en main.
              consigne: AnimatedOpacity(
                opacity: _charge && !_consigneVue ? 1 : 0,
                duration: reduit ? Duration.zero : dureeFondu3d,
                curve: courbeFondu3d,
                child: const ConsigneGeste3d(),
              ),
              titre: widget.titre,
              attribution: widget.attribution,
              sourceRef: widget.sourceRef,
              onSource: (source) => ouvrirSourceModele(context, source),
            ),
          ),
        ),
      ],
    );
  }
}
