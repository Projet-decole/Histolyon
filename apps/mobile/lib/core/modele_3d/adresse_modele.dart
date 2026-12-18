/// L'adresse à donner à la visionneuse pour le modèle [modele] (#229).
///
/// Sur Android, `model_viewer_plus` sert lui-même les assets Flutter à sa vue
/// web : le chemin de l'asset (`assets/modeles/…`) suffit. Sur le web, la
/// visionneuse est un élément de la page, qui résout ce chemin depuis
/// l'adresse de la page ; or Flutter web sert les assets sous `assets/` à
/// côté d'elle, d'où le double `assets/assets/` (comme les tuiles, DEC-119).
/// Un modèle distant (`https://…`) garde son adresse.
Uri adresseModele(Uri modele, {required bool web, required Uri page}) {
  if (!web || modele.hasScheme) return modele;
  return page.resolve('assets/').resolve(modele.toString());
}
