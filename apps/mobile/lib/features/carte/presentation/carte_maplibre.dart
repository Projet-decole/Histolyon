import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/foundation.dart' show ValueListenable, kIsWeb;
import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter/services.dart' show HapticFeedback, PlatformException;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre/maplibre.dart';

import '../../../core/session/session_providers.dart';
import '../../../core/trace/projection.dart';
import '../domain/cadrage_carte.dart';
import '../domain/parcours_sur_carte.dart';
import '../domain/trajet_etapes.dart';
import 'couche_pins.dart';
import 'couche_trace.dart';
import 'hauteur_stable.dart';
import 'decouverte.dart';
import 'mouvement.dart';

/// TOK-DUR-STANDARD (MOUVEMENT.md) : retour de la carte dans l'emprise.
const _dureeStandard = Duration(milliseconds: 250);

/// La carte MapLibre de Lyon (CAP-D1.1), dans l'emprise des tuiles.
///
/// Vue native : elle ne s'instancie pas dans un test de widget. La logique de
/// cadrage est dans `domain/cadrage_carte.dart`, testée à part ; ce widget ne
/// fait que l'appliquer.
///
/// Le centre est borné selon le zoom (voir `bornesDuCentre`) : quand un geste
/// s'achève, les bornes suivent le nouveau zoom, et si le centre en sort, la
/// carte revient dans l'emprise, sans message (CAP-D1.1, « Hors emprise »).
/// Rotation et inclinaison sont coupées : le MVP ne demande que déplacement
/// et zoom (CF3), et le calcul des bornes suppose une carte orientée au nord.
class CarteMapLibre extends ConsumerStatefulWidget {
  const CarteMapLibre({
    super.key,
    required this.style,
    this.parcours,
    this.onEtape,
    this.basOccupe,
    this.position,
  });

  /// Style MapLibre (JSON) : fond de carte et source des tuiles.
  final String style;

  /// Parcours en cours, dessiné sur la carte ; elle se recadre dessus à son
  /// arrivée, puis suit le chemin jusqu'à chaque nouvelle étape (CAP-D3.4 R4,
  /// TOK-CHO-TRAJET-ETAPE).
  final ParcoursSurCarte? parcours;
  final ValueChanged<int>? onEtape;

  /// Hauteur occupée en bas de l'écran par le panneau : le recadrage vise la
  /// zone qui reste libre.
  final ValueListenable<double>? basOccupe;

  /// Où l'on en est le long du parcours : cette carte la fait avancer.
  final ValueNotifier<PositionBalade?>? position;

  @override
  ConsumerState<CarteMapLibre> createState() => _CarteMapLibreState();
}

class _CarteMapLibreState extends ConsumerState<CarteMapLibre>
    with TickerProviderStateMixin {
  MapController? _controleur;
  MapCamera? _camera;

  /// Zoom pour lequel les bornes du centre sont calculées ; `null` avant le
  /// premier geste (zoom de départ).
  double? _zoomDesBornes;

  Size _ecran = Size.zero;

  /// Le style est chargé : la caméra peut bouger.
  bool _prete = false;

  @override
  void didUpdateWidget(CarteMapLibre ancien) {
    super.didUpdateWidget(ancien);
    final (avant, apres) = (ancien.parcours, widget.parcours);
    if (apres == null) {
      if (avant != null) _oublier();
    } else if (avant == null ||
        avant.id != apres.id ||
        apres.recommence(avant)) {
      _poserApresImage(apres.courante);
      _montrer(apres.tout);
    } else if (avant.courante != apres.courante) {
      _aller(apres);
    }
  }

  /// Glissement de la carte sur le web. MapLibre GL JS saute à l'arrivée dès
  /// que son vol dépasserait la durée demandée : on le mène donc d'ici.
  late final AnimationController _glissement;
  ({Geographic centre, double zoom})? _de;
  ({Geographic centre, double zoom})? _vers;

  void _glisser() {
    final (de, vers) = (_de, _vers);
    if (de == null || vers == null) return;
    final vue = vueEntre(de, vers, courbeBascule.transform(_glissement.value));
    _controleur?.moveCamera(center: vue.centre, zoom: vue.zoom);
  }

  @override
  void initState() {
    super.initState();
    _glissement = AnimationController(vsync: this)..addListener(_glisser);
    _marche = AnimationController(vsync: this)..addListener(_image);
  }

  @override
  void dispose() {
    _oublier();
    _glissement.dispose();
    _marche.dispose();
    super.dispose();
  }

  /// Le trajet en cours vers une étape (TOK-CHO-TRAJET-ETAPE), et la vue d'où
  /// il part. La caméra est menée d'ici, image par image, pour rester collée au
  /// tracé que Flutter dessine.
  late final AnimationController _marche;
  TrajetEtapes? _trajet;
  Vue? _vueDepart;

  /// Le trajet que l'on vient d'abréger, le temps d'en rejoindre l'arrivée.
  TrajetEtapes? _abrege;
  int _pasFaits = 0;

  /// Depuis le panneau, la liste ou un pin, en avant ou en arrière : le même
  /// trajet. Il repart d'où l'on est si un autre était en cours.
  Future<void> _aller(ParcoursSurCarte parcours) async {
    _arreterTrajet();
    _glissement.stop();
    final demande = _demande;
    // Sans carte prête, la position reste nulle : tout est déjà à l'arrivée.
    if (!_prete) return;
    await carteDecouverte(context);
    final camera = _camera;
    if (!mounted || demande != _demande) return;
    final cible = parcours.courante;
    final de = widget.position?.value?.avancement ?? cible.toDouble();
    if (camera == null ||
        _ecran.isEmpty ||
        de == cible ||
        mouvementReduit(context)) {
      _poser(cible);
      // Le panneau se replie d'abord : il cache encore une partie de la carte.
      return _montrer([parcours.etapes[cible].lieu]);
    }
    final trajet = TrajetEtapes(
      segments: parcours.segments,
      de: de,
      vers: cible,
      ecran: _ecran,
    );
    _trajet = trajet;
    _vueDepart = (centre: camera.center, zoom: camera.zoom);
    _pasFaits = 0;
    _marche.duration = Duration(microseconds: (trajet.duree * 1e6).round());
    try {
      await _marche.forward(from: 0).orCancel;
    } on TickerCanceled {
      return; // interrompu, ou remplacé par un autre trajet
    }
    _trajet = null;
    _poser(cible);
    _recadrer(_ecran);
  }

  void _image() {
    final (trajet, depart) = (_trajet, _vueDepart);
    if (depart == null) return;
    if (_abrege case final abrege?) {
      final ecoule = _marche.value * _marche.duration!.inMilliseconds;
      final vue = vueEntre(
        depart,
        abrege.vueFinale(_marges()),
        courbeBascule.transform(
          (ecoule / dureeStandard.inMilliseconds).clamp(0.0, 1.0),
        ),
      );
      _controleur?.moveCamera(center: vue.centre, zoom: vue.zoom);
      return;
    }
    if (trajet == null) return;
    final t = _marche.value * trajet.duree;
    final vue = trajet.vueA(t, depart, _marges());
    _controleur?.moveCamera(center: vue.centre, zoom: vue.zoom);
    widget.position?.value = trajet.positionA(t);
    final faits = trajet.pasFaitsA(t);
    if (faits > _pasFaits) {
      if (faits == trajet.instants.length) {
        HapticFeedback.mediumImpact(); // TOK-HAP-FRANC
      } else {
        HapticFeedback.selectionClick(); // TOK-HAP-PAS
      }
    }
    _pasFaits = faits;
  }

  /// Coupe le trajet : le tracé est à l'arrivée, la carte reste où elle est.
  bool _couperTrajet() {
    final trajet = _trajet;
    if (trajet == null) return false;
    _arreterTrajet();
    _poser(trajet.vers);
    return true;
  }

  void _poser(int etape) =>
      widget.position?.value = PositionBalade.posee(etape);

  /// Le panneau écoute la position : elle ne change pas pendant que l'arbre se
  /// construit.
  void _poserApresImage(int etape) {
    _arreterTrajet();
    final position = widget.position;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _prete) position?.value = PositionBalade.posee(etape);
    });
  }

  void _oublier() {
    _arreterTrajet();
    final position = widget.position;
    WidgetsBinding.instance.addPostFrameCallback((_) => position?.value = null);
  }

  void _arreterTrajet() {
    _demande++;
    _trajet = null;
    _abrege = null;
    _marche.stop();
  }

  /// Ce qui couvre la carte en ce moment. Les gouttes montent au-dessus de
  /// leur lieu : plus de marge en haut.
  EdgeInsets _marges() => EdgeInsets.fromLTRB(
    TOK_SPACE_XXL,
    MediaQuery.paddingOf(context).top + 2 * TOK_SPACE_XXXL,
    TOK_SPACE_XXL,
    (widget.basOccupe?.value ?? 0) + TOK_SPACE_XL,
  );

  /// Numéro du dernier recadrage demandé : un nouveau remplace celui qui
  /// attend encore.
  int _demande = 0;

  /// Recadre sur [points], une fois le panneau du bas posé.
  Future<void> _montrer(List<PointTrace> points) async {
    final demande = ++_demande;
    if (widget.basOccupe case final bas?) await hauteurStable(bas);
    if (!mounted || demande != _demande || !_prete || _ecran.isEmpty) return;
    final vue = cadrerSur(points, _ecran, _marges());
    // Mouvement réduit : la carte se place d'un coup (MOUVEMENT.md R4).
    if (mouvementReduit(context)) {
      await _controleur?.moveCamera(center: vue.centre, zoom: vue.zoom);
    } else {
      await _animer(vue.centre, zoom: vue.zoom, duree: dureeLongue);
    }
  }

  /// Un déplacement remplacé par un autre, ou par le doigt, se termine en
  /// erreur dans le plugin : c'est l'usage normal, pas une panne.
  Future<void> _animer(
    Geographic centre, {
    double? zoom,
    required Duration duree,
  }) async {
    if (kIsWeb) {
      final camera = _camera;
      if (camera == null) return;
      _de = (centre: camera.center, zoom: camera.zoom);
      _vers = (centre: centre, zoom: zoom ?? camera.zoom);
      _glissement.duration = duree;
      return _glissement
          .forward(from: 0)
          .orCancel
          .then(
            (_) => _recadrer(_ecran),
            onError: (_) {}, // remplacé par un autre, ou par le doigt
          );
    }
    try {
      await _controleur?.animateCamera(
        center: centre,
        zoom: zoom,
        nativeDuration: duree,
      );
    } on PlatformException catch (e) {
      if (e.code != 'CancellationException') rethrow;
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, contraintes) {
      final ecran = contraintes.biggest;
      _ecran = ecran;
      final depart = zoomDeDepart(ecran);
      final centreDepart = contraindre(
        bellecour,
        bornesDuCentre(ecran, depart),
      );
      final carte = MapLibreMap(
        options: MapOptions(
          initStyle: widget.style,
          initCenter: centreDepart,
          initZoom: depart,
          minZoom: zoomCouvrant(ecran),
          maxZoom: zoomMax,
          maxBounds: bornesDuCentre(ecran, _zoomDesBornes ?? depart),
          gestures: const MapGestures(
            rotate: false,
            pan: true,
            zoom: true,
            pitch: false,
          ),
        ),
        onMapCreated: (controleur) => _controleur = controleur,
        // Les pins de la plage d'époques (CAP-D2.1).
        children: [
          if (widget.parcours case final p?)
            CoucheTrace(parcours: p, position: widget.position),
          CouchePins(
            parcours: widget.parcours,
            onEtape: widget.onEtape,
            position: widget.position,
          ),
        ],
        onEvent: (evenement) => switch (evenement) {
          MapEventMoveCamera(:final camera) => _camera = camera,
          // Sur le web, MapLibre GL JS ne publie la caméra qu'au premier
          // mouvement : sans elle, la couche de pins reste vide. Un saut sur
          // place, invisible, la publie (DEC-119, #222).
          MapEventStyleLoaded() => _auChargement(centreDepart, depart),
          // Le doigt reprend la main sur un glissement ou un trajet en cours.
          MapEventStartMoveCamera(reason: CameraChangeReason.apiGesture) =>
            _laisserLaMain(),
          MapEventCameraIdle() => _recadrer(ecran),
          MapEventClick() => _toucher(),
          _ => null,
        },
      );
      return Listener(
        onPointerDown: _poserLeDoigt,
        onPointerMove: _bougerLeDoigt,
        onPointerUp: (_) => _leverLeDoigt(),
        onPointerCancel: (_) => _leverLeDoigt(),
        onPointerSignal: (_) => _laisserLaMain(),
        child: carte,
      );
    },
  );

  /// Où le doigt s'est posé pendant un trajet.
  Offset? _doigt;

  /// Le doigt suspend le trajet : mener la caméra annulerait son geste. La
  /// suite dit ce qu'il voulait (DEC-125) : glisser libère la carte, toucher
  /// rejoint l'arrivée, toucher un pin repart d'ici.
  void _poserLeDoigt(PointerDownEvent e) {
    if (_abrege != null) _arreterTrajet();
    if (_trajet == null) return;
    _doigt = e.position;
    _marche.stop();
  }

  void _bougerLeDoigt(PointerMoveEvent e) {
    final depart = _doigt;
    if (depart == null || (e.position - depart).distance < kTouchSlop) return;
    _doigt = null;
    _laisserLaMain();
  }

  void _leverLeDoigt() {
    if (_doigt == null) return;
    _doigt = null;
    // Le toucher d'un pin, s'il y en a un, passe d'abord.
    final suspendu = _trajet;
    Future<void>.delayed(const Duration(milliseconds: 60), () {
      if (mounted && suspendu != null && _trajet == suspendu) _toucherTrajet();
    });
  }

  void _laisserLaMain() {
    _glissement.stop();
    if (!_couperTrajet() && _abrege != null) _arreterTrajet();
  }

  /// Toucher la carte hors d'un pin ferme l'aperçu (CAP-D2.4 R5), et pose tout
  /// de suite l'arrivée d'un trajet en cours (DEC-125).
  void _toucher() {
    ref.read(pinCourantProvider.notifier).definir(null);
    _toucherTrajet();
  }

  void _toucherTrajet() {
    final trajet = _trajet;
    if (!_couperTrajet() || trajet == null) return;
    _abreger(trajet);
  }

  /// Rejoint tout de suite l'arrivée de [trajet]. Le panneau se rouvre en même
  /// temps : la vue visée suit sa hauteur, image par image.
  void _abreger(TrajetEtapes trajet) {
    final camera = _camera;
    if (camera == null) return;
    _vueDepart = (centre: camera.center, zoom: camera.zoom);
    _abrege = trajet;
    _marche.duration = dureeStandard + dureeCourte;
    _marche.forward(from: 0).whenCompleteOrCancel(() {
      if (_abrege != trajet) return;
      _abrege = null;
      if (mounted) _recadrer(_ecran);
    });
  }

  void _auChargement(Geographic centre, double zoom) {
    if (kIsWeb) _controleur?.moveCamera(center: centre, zoom: zoom);
    _prete = true;
    // Un parcours repris au lancement (DEC-123).
    if (widget.parcours case final p?) {
      _poser(p.courante);
      _montrer(p.tout);
    }
  }

  void _recadrer(Size ecran) {
    final camera = _camera;
    if (camera == null ||
        !mounted ||
        _glissement.isAnimating ||
        _trajet != null ||
        _abrege != null) {
      return;
    }
    if (camera.zoom != _zoomDesBornes) {
      setState(() => _zoomDesBornes = camera.zoom);
    }
    final centre = contraindre(
      camera.center,
      bornesDuCentre(ecran, camera.zoom),
    );
    final horsEmprise =
        (centre.lon - camera.center.lon).abs() > 1e-9 ||
        (centre.lat - camera.center.lat).abs() > 1e-9;
    if (horsEmprise) {
      _animer(centre, duree: _dureeStandard);
    }
  }
}
