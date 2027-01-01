import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre/maplibre.dart';

import '../../../core/session/session_providers.dart';
import '../domain/cadrage_carte.dart';
import '../domain/parcours_sur_carte.dart';
import '../domain/pins_visibles.dart';
import '../domain/regroupement_pins.dart';
import '../domain/trajet_etapes.dart';
import 'mouvement.dart';
import 'pastille_cluster.dart';
import 'pastille_etape.dart';
import 'pastille_pin.dart';

/// TOK-DUR-STANDARD (MOUVEMENT.md) : rapprochement sur un cluster.
const _dureeStandard = Duration(milliseconds: 250);

/// Opacité d'un lieu hors du parcours en cours (MOUVEMENT.md).
const opaciteHorsParcours = 0.35;

/// Les pins de la plage d'époques, posés sur la carte (CAP-D2.1), regroupés
/// quand leurs pastilles se chevauchent (DEC-114). À placer dans
/// `MapLibreMap.children` : la couche se recalcule à chaque mouvement de la
/// caméra. Pendant le chargement ou en cas d'échec, la carte reste seule.
/// Le toucher d'un pin en fait le pin courant : l'écran ouvre son aperçu, ou
/// le met à jour s'il est déjà ouvert (CAP-D2.4 R6), sans bouger la carte.
class CouchePins extends ConsumerWidget {
  const CouchePins({super.key, this.parcours, this.onEtape, this.position});

  /// Parcours en cours : ses étapes sont numérotées, jamais regroupées,
  /// toujours visibles, et les autres lieux s'estompent (CAP-D3.4 R5).
  final ParcoursSurCarte? parcours;

  /// Toucher d'une étape, par son index.
  final ValueChanged<int>? onEtape;

  /// Où l'on en est pendant un trajet d'une étape à une autre.
  final ValueListenable<PositionBalade?>? position;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final parcours = this.parcours;
    final etapes = parcours?.etapes ?? const <EtapeSurCarte>[];
    final slugsEtapes = {for (final e in etapes) e.slug};
    final pins = [
      for (final p in ref.watch(pinsVisiblesProvider).value ?? const [])
        if (!slugsEtapes.contains(p.slug)) p,
    ];
    final courant = ref.watch(pinCourantProvider);
    final controleur = MapController.maybeOf(context);
    final camera = MapCamera.maybeOf(context);
    if (controleur == null ||
        camera == null ||
        (pins.isEmpty && etapes.isEmpty)) {
      return const SizedBox.shrink();
    }
    final ecrans = controleur.toScreenLocations([
      for (final p in pins) Geographic(lon: p.lon, lat: p.lat),
    ]);
    final groupes = regrouper([
      for (final (i, p) in pins.indexed) (pin: p, ecran: ecrans[i]),
    ], actif: camera.zoom < zoomMax - 0.01);
    // L'étape courante se dessine en dernier, au-dessus de ses voisines.
    final ordre = [for (var i = 0; i < etapes.length; i++) i]
      ..sort(
        (a, b) => a == parcours!.courante
            ? 1
            : b == parcours.courante
            ? -1
            : b.compareTo(a),
      );
    Widget estomper(Widget pin, {bool saufSi = false}) => AnimatedOpacity(
      opacity: parcours == null || saufSi ? 1 : opaciteHorsParcours,
      duration: dureeAdaptee(context, dureeStandard),
      curve: courbeApparition,
      child: pin,
    );
    return WidgetLayer(
      allowInteraction: true,
      markers: [
        for (final g in groupes)
          if (g.estCluster)
            Marker(
              point: Geographic(lon: g.lon, lat: g.lat),
              size: const Size.square(taillePastille),
              child: estomper(
                PastilleCluster(
                  key: ValueKey('cluster-${g.pins.first.slug}'),
                  nombre: g.pins.length,
                  onTap: () => controleur.animateCamera(
                    center: Geographic(lon: g.lon, lat: g.lat),
                    zoom: (camera.zoom + 2).clamp(0, zoomMax),
                    nativeDuration: _dureeStandard,
                  ),
                ),
              ),
            )
          else
            Marker(
              point: Geographic(lon: g.lon, lat: g.lat),
              size: const Size.square(taillePastille),
              alignment: Alignment.bottomCenter,
              child: estomper(
                saufSi: g.pins.single.slug == courant,
                PastillePin(
                  key: ValueKey(g.pins.single.slug),
                  pin: g.pins.single,
                  selectionne: g.pins.single.slug == courant,
                  onTap: () => ref
                      .read(pinCourantProvider.notifier)
                      .definir(g.pins.single.slug),
                ),
              ),
            ),
        for (final i in ordre)
          Marker(
            point: Geographic(lon: etapes[i].lieu.lon, lat: etapes[i].lieu.lat),
            size: const Size.square(taillePastille),
            alignment: Alignment.bottomCenter,
            child: PastilleEtape(
              key: ValueKey('etape-${etapes[i].slug}'),
              index: i,
              titre: etapes[i].titre,
              lue: etapes[i].lue,
              courante: parcours!.courante,
              position: position,
              onTap: () => onEtape?.call(i),
            ),
          ),
      ],
    );
  }
}
