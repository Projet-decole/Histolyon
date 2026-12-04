import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/icones/icone.dart';
import '../../../core/modele_3d/scene_3d.dart';
import '../../../core/navigation/bouton_retour.dart';
import '../../../core/router/route_names.dart';
import '../domain/fiche_pin.dart';
import 'recit_qui_s_ecrit.dart';

/// Consultation approfondie d'un pin (CAP-D2.5, ECR-PIN-CONSULTATION-APPROFONDIE),
/// ouverte au-dessus des onglets : en-tête, récit, encarts, puis « Sources »,
/// en un seul défilement (DEC-32).
///
/// Pas encore ici : « Étape suivante » (parcours pas à pas).
class PinEcran extends ConsumerStatefulWidget {
  const PinEcran({super.key, required this.slug});

  final String slug;

  @override
  ConsumerState<PinEcran> createState() => _PinEcranState();
}

class _PinEcranState extends ConsumerState<PinEcran> {
  bool _fermetureDemandee = false;

  /// R9 : message éphémère puis retour gracieux à la carte. Déclenché depuis
  /// `build`, qui suit toujours le slug courant : go_router peut réutiliser
  /// l'écran quand un lien change seulement le slug.
  void _fermerPinRetire() {
    if (_fermetureDemandee) return;
    _fermetureDemandee = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ce pin a été retiré. Retour à la carte.'),
        ),
      );
      context.goNamed(RouteNames.carte);
    });
  }

  @override
  Widget build(BuildContext context) {
    final fiche = ref.watch(fichePinProvider(widget.slug));
    if (fiche.value is FicheRetiree) _fermerPinRetire();
    return Scaffold(
      appBar: AppBar(leading: const BoutonRetour()),
      body: switch (fiche) {
        AsyncData(value: FicheDisponible() && final f) => _Fiche(f),
        AsyncError() => _Erreur(
          onReessayer: () => ref.invalidate(fichePinProvider(widget.slug)),
        ),
        _ => const _Chargement(),
      },
    );
  }
}

class _Chargement extends StatelessWidget {
  const _Chargement();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: TOK_SPACE_MD),
          Text('Chargement', style: TOK_TYPO_UI_MD),
        ],
      ),
    );
  }
}

class _Erreur extends StatelessWidget {
  const _Erreur({required this.onReessayer});

  final VoidCallback onReessayer;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Erreur de chargement', style: TOK_TYPO_UI_LG),
          const SizedBox(height: TOK_SPACE_MD),
          OutlinedButton(
            onPressed: onReessayer,
            child: const Text('Réessayer'),
          ),
        ],
      ),
    );
  }
}

class _Fiche extends StatefulWidget {
  const _Fiche(this.fiche);

  final FicheDisponible fiche;

  @override
  State<_Fiche> createState() => _FicheState();
}

class _FicheState extends State<_Fiche> {
  bool _recitEcrit = false;

  @override
  Widget build(BuildContext context) {
    final fiche = widget.fiche;
    final pin = fiche.pin;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        TOK_SPACE_LG,
        TOK_SPACE_SM,
        TOK_SPACE_LG,
        TOK_SPACE_XXL,
      ),
      children: [
        // En-tête : titre sans préfixe, catégorie, époque.
        Text(pin.titre, style: TOK_TYPO_DISPLAY_LG),
        const SizedBox(height: TOK_SPACE_MD),
        Wrap(
          spacing: TOK_SPACE_SM,
          runSpacing: TOK_SPACE_SM,
          children: [
            _Chip(pin.categorie, icone: Icone.pourCategorie(pin.categorieSlug)),
            for (final e in pin.epoqueLibelles) _Chip(e),
          ],
        ),
        const SizedBox(height: TOK_SPACE_XL),
        // Récit : pas de libellé de section, le récit est l'écran. Il
        // s'écrit sous les yeux du lecteur (#204).
        RecitQuiSEcrit(
          paragraphes: _paragraphes(pin.narration),
          style: TOK_TYPO_BODY_LG,
          onTermine: () => setState(() => _recitEcrit = true),
        ),
        // Encarts, « Voir en 3D » et sources viennent une fois le récit
        // écrit ; invisibles, ils ne réagissent pas au toucher.
        IgnorePointer(
          ignoring: !_recitEcrit,
          child: AnimatedOpacity(
            opacity: _recitEcrit ? 1 : 0,
            duration: const Duration(milliseconds: 250), // TOK-DUR-STANDARD
            curve: const Cubic(0, 0, 0.2, 1), // TOK-CRV-EASE-OUT
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final fait in fiche.leSaviezVous) ...[
                  _SaviezVous(fait),
                  const SizedBox(height: TOK_SPACE_LG),
                ],
                // CAP-D8.1 : seulement si le pin a un modèle avec sa source.
                if (fiche.modele3d case final m?) ...[
                  _Vignette3d(m),
                  const SizedBox(height: TOK_SPACE_XL),
                ],
                const SizedBox(height: TOK_SPACE_MD),
                _Sources(pin.sources),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Les paragraphes sont séparés par une ligne vide ; les retours à la ligne
  /// simples viennent du YAML et ne sont pas des coupures voulues.
  static List<String> _paragraphes(String texte) => [
    for (final p in texte.split(RegExp(r'\n\s*\n')))
      if (p.trim().isNotEmpty) p.trim().replaceAll(RegExp(r'\s*\n\s*'), ' '),
  ];
}

/// COMP-CHIP-CATEGORIE / COMP-CHIP-EPOQUE, en affichage seul au MVP.
class _Chip extends StatelessWidget {
  const _Chip(this.libelle, {this.icone});

  final String libelle;

  /// Icône de catégorie en 20 px (ICONES.md R2) ; aucune pour une époque.
  final Icone? icone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: TOK_SPACE_MD,
        vertical: TOK_SPACE_XS,
      ),
      decoration: BoxDecoration(
        color: TOK_COLOR_FOND_SECONDAIRE,
        borderRadius: BorderRadius.circular(TOK_RADIUS_PILL),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icone case final icone?) ...[
            IconeApp(
              icone,
              taille: TailleIcone.md,
              couleur: TOK_COLOR_TEXTE_PRINCIPAL,
            ),
            const SizedBox(width: TOK_SPACE_XS),
          ],
          Text(libelle, style: TOK_TYPO_UI_MD),
        ],
      ),
    );
  }
}

/// COMP-SAVIEZ-VOUS : encart distinct du récit (CAP-D2.6 R2).
class _SaviezVous extends StatelessWidget {
  const _SaviezVous(this.fait);

  final String fait;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(TOK_SPACE_LG),
      decoration: BoxDecoration(
        color: TOK_COLOR_FOND_SECONDAIRE,
        borderRadius: BorderRadius.circular(TOK_RADIUS_MD),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconeApp(
                Icone.uiLeSaviezVous,
                couleur: TOK_COLOR_TEXTE_SECONDAIRE,
              ),
              const SizedBox(width: TOK_SPACE_SM),
              Text('Le saviez-vous', style: TOK_TYPO_UI_LG),
            ],
          ),
          const SizedBox(height: TOK_SPACE_SM),
          Text(fait, style: TOK_TYPO_BODY_MD),
        ],
      ),
    );
  }
}

/// Point d'accès à la 3D (CAP-D8.1, DEC-117) : un carré où le modèle tourne
/// lentement, sans se manipuler, et un bouton d'agrandissement en bas à
/// droite qui ouvre la visionneuse plein écran, comme le toucher du carré.
/// Le crédit du modèle est en légende, exigé par sa licence.
class _Vignette3d extends StatelessWidget {
  const _Vignette3d(this.modele);

  final Modele3dContenu modele;

  void _ouvrir(BuildContext context) => context.pushNamed(
    RouteNames.modele3d,
    pathParameters: {'slug': modele.slug},
    queryParameters: {
      'chemin': modele.chemin,
      'titre': modele.titre,
      'attribution': ?modele.attribution,
      'echelle': ?modele.echelle,
      'source': ?modele.lienSource,
    },
  );

  @override
  Widget build(BuildContext context) {
    final attribution = modele.attribution;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GestureDetector(
          key: const Key('vignette-3d'),
          behavior: HitTestBehavior.opaque,
          onTap: () => _ouvrir(context),
          child: AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(TOK_RADIUS_LG),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const ColoredBox(color: TOK_COLOR_FOND_SECONDAIRE),
                  ExcludeSemantics(
                    child: Scene3d(
                      modele: Uri.parse(modele.chemin),
                      description: modele.titre,
                      manipulable: false,
                      fond: TOK_COLOR_FOND_SECONDAIRE,
                      echelle: modele.echelle,
                    ),
                  ),
                  Positioned(
                    right: TOK_SPACE_XS,
                    bottom: TOK_SPACE_XS,
                    child: Semantics(
                      button: true,
                      label: 'Voir en 3D : ouvre une reconstitution 3D', // R7
                      excludeSemantics: true,
                      child: IconButton(
                        tooltip: 'Voir en 3D',
                        onPressed: () => _ouvrir(context),
                        icon: const PastilleIcone(
                          Icone.uiAgrandir,
                          fond: TOK_COLOR_FOND_PRINCIPAL,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (attribution != null && attribution.isNotEmpty) ...[
          const SizedBox(height: TOK_SPACE_SM),
          Text(
            attribution,
            style: TOK_TYPO_UI_SM.copyWith(color: TOK_COLOR_TEXTE_SECONDAIRE),
          ),
        ],
      ],
    );
  }
}

/// COMP-ZONE-SOURCES en consultation : chaque source avec son crédit (R6).
class _Sources extends StatelessWidget {
  const _Sources(this.sources);

  final List<SourceContenu> sources;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),
        const SizedBox(height: TOK_SPACE_SM),
        Text('Sources', style: TOK_TYPO_DISPLAY_SM),
        const SizedBox(height: TOK_SPACE_SM),
        for (final s in sources)
          Padding(
            padding: const EdgeInsets.only(bottom: TOK_SPACE_SM),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.reference, style: TOK_TYPO_BODY_SM),
                Text(
                  s.credit,
                  style: TOK_TYPO_BODY_SM.copyWith(
                    color: TOK_COLOR_TEXTE_SECONDAIRE,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
