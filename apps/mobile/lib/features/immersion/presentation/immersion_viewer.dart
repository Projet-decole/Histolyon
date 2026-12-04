import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Vue de départ : de biais, un peu en hauteur, à la distance qui fait
/// tenir tout le modèle à l'écran (`auto`).
const _cameraDepart = '30deg 70deg auto';
const _cameraProche = 'auto 0deg 0.05m';
const _cameraHaute = 'auto 90deg auto';
const _sensibiliteCamera = '0.5';

typedef ImmersionViewerBuilder = Widget Function(
  BuildContext context,
  Uri modelRef,
);

class ImmersionViewer extends StatefulWidget {
  const ImmersionViewer({
    super.key,
    required this.modelRef,
    required this.titre,
    required this.onBack,
    this.sourceRef,
    this.attribution,
    this.scale,
    this.cameraOrbit,
    this.cameraTarget,
    this.viewerBuilder,
  });

  final Uri modelRef;
  final Uri? sourceRef;
  final String titre;
  final String? attribution;
  final VoidCallback onBack;
  final String? scale;
  final String? cameraOrbit;
  final String? cameraTarget;
  final ImmersionViewerBuilder? viewerBuilder;

  @override
  State<ImmersionViewer> createState() => _ImmersionViewerState();
}

class _ImmersionViewerState extends State<ImmersionViewer> {
  bool _error = false;
  int _tentative = 0;

  Future<void> _ouvrirSource(BuildContext context, Uri sourceRef) async {
    final ouverte = await launchUrl(sourceRef);
    if (!ouverte && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d’ouvrir la source.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sourceRef = widget.sourceRef;
    final attribution = widget.attribution;
    final viewer =
        widget.viewerBuilder?.call(context, widget.modelRef) ??
        ModelViewer(
          key: ValueKey(_tentative),
          src: widget.modelRef.toString(),
          alt: widget.titre,
          ar: false,
          cameraControls: true,
          disablePan: false,
          // Rotation lente au repos, arrêtée dès qu'on touche le modèle :
          // elle montre qu'il se manipule. Coupée en mouvement réduit.
          autoRotate: !(MediaQuery.maybeDisableAnimationsOf(context) ?? false),
          autoRotateDelay: 0,
          rotationPerSecond: '12deg',
          loading: Loading.eager,
          scale: widget.scale,
          cameraTarget: widget.cameraTarget,
          cameraOrbit: widget.cameraOrbit ?? _cameraDepart,
          minCameraOrbit: _cameraProche,
          maxCameraOrbit: _cameraHaute,
          javascriptChannels: {
            JavascriptChannel(
              'HistoLyon',
              onMessageReceived: (message) {
                if (message.message == 'error' && mounted) {
                  setState(() => _error = true);
                }
              },
            ),
          },
          relatedJs:
              """
            const viewer = document.querySelector('model-viewer');
            viewer.setAttribute('orbit-sensitivity', '$_sensibiliteCamera');
            viewer.addEventListener(
              'error',
              () => {
                if (typeof HistoLyon !== 'undefined') {
                  HistoLyon.postMessage('error');
                }
              }
            );
          """,
        );

    return Stack(
      fit: StackFit.expand,
      children: [
        viewer,
        if (_error)
          Center(
            child: Material(
              borderRadius: BorderRadius.circular(TOK_RADIUS_LG),
              child: Padding(
                padding: const EdgeInsets.all(TOK_SPACE_LG),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('La visionneuse 3D est indisponible.'),
                    TextButton(
                      onPressed: () => setState(() {
                        _error = false;
                        _tentative++;
                      }),
                      child: const Text('Réessayer'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        Positioned(
          top: 0,
          left: 0,
          child: SafeArea(
            bottom: false,
            child: IconButton.filledTonal(
              tooltip: 'Retour au pin',
              onPressed: widget.onBack,
              icon: const Icon(Icons.arrow_back),
            ),
          ),
        ),
        Positioned(
          top: 0,
          right: 0,
          child: SafeArea(
            child: IgnorePointer(
              child: Material(
                color: theme.colorScheme.surfaceContainer,
                borderRadius: BorderRadius.circular(TOK_RADIUS_LG),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: TOK_SPACE_MD,
                    vertical: TOK_SPACE_SM,
                  ),
                  child: Text(
                    'Glisser : tourner · 2 doigts : déplacer / zoomer',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Material(
            color: theme.colorScheme.surfaceContainer,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: TOK_SPACE_LG,
                  vertical: TOK_SPACE_SM,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.titre, style: theme.textTheme.titleMedium),
                    if (attribution != null && attribution.isNotEmpty)
                      Text(attribution, style: theme.textTheme.bodySmall),
                    if (sourceRef != null)
                      TextButton.icon(
                        onPressed: () => _ouvrirSource(context, sourceRef),
                        icon: const Icon(Icons.open_in_new),
                        label: const Text('Voir la source et la licence'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
