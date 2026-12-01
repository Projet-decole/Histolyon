import 'package:flutter/material.dart';

import 'immersion_viewer.dart';

const _modelUrl = String.fromEnvironment('SKETCHFAB_MODEL_URL');
const _sourceUrl = String.fromEnvironment('SKETCHFAB_MODEL_SOURCE_URL');
const _slugFontaine = 'fontaine-bartholdi';
const _titreFontaine = 'Fontaine Bartholdi, Place des Terreaux, Lyon';

class Modele3dEcran extends StatelessWidget {
  const Modele3dEcran({
    super.key,
    required this.slug,
    this.modelUrl = _modelUrl,
    this.sourceUrl = _sourceUrl,
    this.viewerBuilder,
  });

  final String slug;
  final String modelUrl;
  final String sourceUrl;
  final ImmersionViewerBuilder? viewerBuilder;

  @override
  Widget build(BuildContext context) {
    final modelRef = _sketchfabUri(modelUrl);
    final sourceRef = _sketchfabUri(sourceUrl);
    if (slug != _slugFontaine || modelRef == null || sourceRef == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Ce modèle 3D est indisponible.'),
              Text(slug),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: ImmersionViewer(
        modelRef: modelRef,
        sourceRef: sourceRef,
        titre: _titreFontaine,
        attribution: 'Modèle par 3Di · Sketchfab',
        viewerBuilder: viewerBuilder,
        onBack: () => Navigator.of(context).maybePop(),
      ),
    );
  }
}

Uri? _sketchfabUri(String value) {
  final uri = Uri.tryParse(value);
  if (uri == null || uri.scheme != 'https' || uri.host != 'sketchfab.com') {
    return null;
  }
  return uri;
}
