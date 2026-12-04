import 'package:flutter/material.dart';

import 'immersion_viewer.dart';

const _modelUrl = String.fromEnvironment('MODEL_3D_URL');
const _sourceUrl = String.fromEnvironment('MODEL_3D_SOURCE_URL');
const _titreModele = String.fromEnvironment('MODEL_3D_TITLE');
const _attributionModele = String.fromEnvironment('MODEL_3D_ATTRIBUTION');
const _echelleModele = String.fromEnvironment('MODEL_3D_SCALE');

class Modele3dEcran extends StatelessWidget {
  const Modele3dEcran({
    super.key,
    required this.slug,
    this.modelUrl = _modelUrl,
    this.sourceUrl,
    this.titre,
    this.attribution,
    this.echelle,
    this.viewerBuilder,
  });

  final String slug;
  final String modelUrl;
  final String? sourceUrl;
  final String? titre;
  final String? attribution;
  final String? echelle;
  final ImmersionViewerBuilder? viewerBuilder;

  @override
  Widget build(BuildContext context) {
    final modelRef = _modeleUri(modelUrl);
    final sourceRef = _sourceUri(sourceUrl ?? _sourceUrl);
    if (modelRef == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Le modèle 3D est indisponible.'),
              Text(modelUrl),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: ImmersionViewer(
        modelRef: modelRef,
        sourceRef: sourceRef,
        titre:
            titre ??
            (_titreModele.isEmpty ? _titreDepuisSlug(slug) : _titreModele),
        attribution:
            attribution ??
            (_attributionModele.isEmpty ? null : _attributionModele),
        scale: echelle ?? (_echelleModele.isEmpty ? null : _echelleModele),
        viewerBuilder: viewerBuilder,
        onBack: () => Navigator.of(context).maybePop(),
      ),
    );
  }
}

Uri? _modeleUri(String value) {
  final uri = Uri.tryParse(value);
  if (uri == null || !uri.path.toLowerCase().endsWith('.glb')) return null;
  // Modèle embarqué (MVP hors ligne) : un asset Flutter déclaré dans pubspec.
  if (!uri.hasScheme && uri.path.startsWith('assets/')) return uri;
  if (uri.scheme == 'https' && uri.host.isNotEmpty) return uri;
  if (uri.scheme == 'http' &&
      const {'localhost', '127.0.0.1', '10.0.2.2', '::1'}.contains(uri.host)) {
    return uri;
  }
  return null;
}

Uri? _sourceUri(String value) {
  final uri = Uri.tryParse(value);
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return null;
  return uri;
}

String _titreDepuisSlug(String slug) => slug
    .split('-')
    .where((part) => part.isNotEmpty)
    .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
    .join(' ');
