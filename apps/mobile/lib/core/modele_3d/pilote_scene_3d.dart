/// Ce qui fait tourner la caméra d'une scène 3D depuis Flutter : la vue web
/// sur Android, l'élément `<model-viewer>` de la page sur le web.
abstract interface class PiloteScene3d {
  /// Tourne de [radians] autour de l'axe vertical, sans lissage, et coupe la
  /// rotation au repos.
  void tourner(double radians);

  /// Fin du geste : un dernier élan de [radians], puis la rotation au repos
  /// reprend après [reprise].
  void relacher(double radians, Duration reprise);
}
