import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre/maplibre.dart';

import '../domain/pins_visibles.dart';
import 'pastille_pin.dart';

/// Les pins de la plage d'époques, posés sur la carte (CAP-D2.1). À placer
/// dans `MapLibreMap.children`. Pendant le chargement ou en cas d'échec, la
/// carte reste seule et manipulable.
class CouchePins extends ConsumerWidget {
  const CouchePins({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pins = ref.watch(pinsVisiblesProvider).value ?? const [];
    return WidgetLayer(
      allowInteraction: true,
      markers: [
        for (final p in pins)
          Marker(
            point: Geographic(lon: p.lon, lat: p.lat),
            size: const Size.square(taillePastille),
            child: PastillePin(pin: p),
          ),
      ],
    );
  }
}
