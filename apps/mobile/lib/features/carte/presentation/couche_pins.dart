import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre/maplibre.dart';

import '../../../core/session/session_providers.dart';
import '../domain/cadrage_carte.dart';
import '../domain/pins_visibles.dart';
import '../domain/regroupement_pins.dart';
import 'pastille_cluster.dart';
import 'pastille_pin.dart';

/// TOK-DUR-STANDARD (MOUVEMENT.md) : rapprochement sur un cluster.
const _dureeStandard = Duration(milliseconds: 250);

/// Les pins de la plage d'époques, posés sur la carte (CAP-D2.1), regroupés
/// quand leurs pastilles se chevauchent (DEC-114). À placer dans
/// `MapLibreMap.children` : la couche se recalcule à chaque mouvement de la
/// caméra. Pendant le chargement ou en cas d'échec, la carte reste seule.
/// Le toucher d'un pin en fait le pin courant : l'écran ouvre son aperçu, ou
/// le met à jour s'il est déjà ouvert (CAP-D2.4 R6), sans bouger la carte.
class CouchePins extends ConsumerWidget {
  const CouchePins({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pins = ref.watch(pinsVisiblesProvider).value ?? const [];
    final courant = ref.watch(pinCourantProvider);
    final controleur = MapController.maybeOf(context);
    final camera = MapCamera.maybeOf(context);
    if (controleur == null || camera == null || pins.isEmpty) {
      return const SizedBox.shrink();
    }
    final ecrans = controleur.toScreenLocations([
      for (final p in pins) Geographic(lon: p.lon, lat: p.lat),
    ]);
    final groupes = regrouper([
      for (final (i, p) in pins.indexed) (pin: p, ecran: ecrans[i]),
    ], actif: camera.zoom < zoomMax - 0.01);
    return WidgetLayer(
      allowInteraction: true,
      markers: [
        for (final g in groupes)
          if (g.estCluster)
            Marker(
              point: Geographic(lon: g.lon, lat: g.lat),
              size: const Size.square(taillePastille),
              child: PastilleCluster(
                key: ValueKey('cluster-${g.pins.first.slug}'),
                nombre: g.pins.length,
                onTap: () => controleur.animateCamera(
                  center: Geographic(lon: g.lon, lat: g.lat),
                  zoom: (camera.zoom + 2).clamp(0, zoomMax),
                  nativeDuration: _dureeStandard,
                ),
              ),
            )
          else
            Marker(
              point: Geographic(lon: g.lon, lat: g.lat),
              size: const Size.square(taillePastille),
              alignment: Alignment.bottomCenter,
              child: PastillePin(
                key: ValueKey(g.pins.single.slug),
                pin: g.pins.single,
                selectionne: g.pins.single.slug == courant,
                onTap: () => ref
                    .read(pinCourantProvider.notifier)
                    .definir(g.pins.single.slug),
              ),
            ),
      ],
    );
  }
}
