import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

typedef ImmersionViewerBuilder = Widget Function(
  BuildContext context,
  Uri modelRef,
);

class ImmersionViewer extends StatefulWidget {
  const ImmersionViewer({
    super.key,
    required this.modelRef,
    required this.sourceRef,
    required this.titre,
    required this.attribution,
    required this.onBack,
    this.viewerBuilder,
  });

  final Uri modelRef;
  final Uri sourceRef;
  final String titre;
  final String attribution;
  final VoidCallback onBack;
  final ImmersionViewerBuilder? viewerBuilder;

  @override
  State<ImmersionViewer> createState() => _ImmersionViewerState();
}

class _ImmersionViewerState extends State<ImmersionViewer> {
  WebViewController? _controller;
  bool _loading = true;
  bool _error = false;
  bool _sourceOuverte = false;

  @override
  void initState() {
    super.initState();
    if (widget.viewerBuilder == null && !kIsWeb) {
      _controller = WebViewController();
      unawaited(_charger(widget.modelRef));
    } else if (kIsWeb) {
      _error = true;
    }
  }

  Future<void> _charger(Uri url) async {
    final controller = _controller;
    if (controller == null) return;

    setState(() {
      _loading = true;
      _error = false;
    });

    try {
      await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await controller.setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) => _mettreAJour(chargement: true),
          onPageFinished: (_) => _mettreAJour(chargement: false),
          onWebResourceError: (error) {
            if (error.isForMainFrame == true) _mettreAJour(erreur: true);
          },
        ),
      );
      await controller.loadRequest(url);
    } on PlatformException {
      _mettreAJour(erreur: true);
    }
  }

  void _mettreAJour({bool? chargement, bool? erreur}) {
    if (!mounted) return;
    setState(() {
      if (chargement != null) _loading = chargement;
      if (erreur != null) _error = erreur;
    });
  }

  Future<void> _retour() async {
    final controller = _controller;
    if (_sourceOuverte && controller != null && await controller.canGoBack()) {
      _sourceOuverte = false;
      await controller.goBack();
      return;
    }
    widget.onBack();
  }

  Future<void> _ouvrirSource() async {
    _sourceOuverte = true;
    await _charger(widget.sourceRef);
  }

  Future<void> _reessayer() async {
    _sourceOuverte = false;
    await _charger(widget.modelRef);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final viewer =
        widget.viewerBuilder?.call(context, widget.modelRef) ??
        (_controller == null
            ? const SizedBox.shrink()
            : WebViewWidget(controller: _controller!));

    return Stack(
      fit: StackFit.expand,
      children: [
        viewer,
        if (_loading && !_error && widget.viewerBuilder == null)
          Center(
            child: Material(
              borderRadius: BorderRadius.circular(TOK_RADIUS_LG),
              child: Padding(
                padding: const EdgeInsets.all(TOK_SPACE_LG),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: TOK_SPACE_MD),
                    Text(
                      'Chargement de la reconstitution…',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
          ),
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
                      onPressed: () => unawaited(_reessayer()),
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
              onPressed: () => unawaited(_retour()),
              icon: const Icon(Icons.arrow_back),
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
                    Text(widget.attribution, style: theme.textTheme.bodySmall),
                    TextButton.icon(
                      onPressed: _controller == null
                          ? null
                          : () => unawaited(_ouvrirSource()),
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('Voir la source sur Sketchfab'),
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
