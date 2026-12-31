import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Thème unique de l'app (AD-10) : construit à la composition root depuis
/// `design_tokens`, pour que les features n'aient jamais de valeur visuelle
/// en dur. Clair uniquement (pas de thème sombre).
///
/// Il reprend les planches de composants de la maquette
/// (`produit/composants/img/`) : coquille, boutons, en-têtes, feuilles,
/// dialogues, messages, chips. Le récit (Lora) reste appliqué explicitement
/// par les features avec les tokens `TOK_TYPO_BODY_*` : le texte par défaut
/// du thème est celui de l'interface (Inter), jamais celui du récit.
ThemeData construireTheme() {
  final couleurs =
      ColorScheme.fromSeed(
        seedColor: TOK_COLOR_PRIMARY,
        brightness: Brightness.light,
      ).copyWith(
        primary: TOK_COLOR_PRIMARY,
        onPrimary: TOK_COLOR_BLANC_NARRATIF,
        primaryContainer: TOK_COLOR_FOND_SECONDAIRE,
        onPrimaryContainer: TOK_COLOR_TEXTE_PRINCIPAL,
        secondary: TOK_COLOR_OR_ACCENT,
        onSecondary: TOK_COLOR_TEXTE_PRINCIPAL,
        surface: TOK_COLOR_FOND_PRINCIPAL,
        onSurface: TOK_COLOR_TEXTE_PRINCIPAL,
        onSurfaceVariant: TOK_COLOR_TEXTE_SECONDAIRE,
        surfaceContainerLowest: TOK_COLOR_BLANC_NARRATIF,
        surfaceContainerLow: TOK_COLOR_BLANC_NARRATIF,
        surfaceContainer: TOK_COLOR_FOND_PRINCIPAL,
        surfaceContainerHigh: TOK_COLOR_FOND_SECONDAIRE,
        surfaceContainerHighest: TOK_COLOR_FOND_TERTIAIRE,
        outline: TOK_COLOR_PRIMARY,
        outlineVariant: TOK_COLOR_FOND_TERTIAIRE,
        error: TOK_COLOR_FONCTIONNEL_ERREUR,
        onError: TOK_COLOR_BLANC_NARRATIF,
        scrim: TOK_COLOR_OVERLAY_SOMBRE,
        shadow: TOK_COLOR_TEXTE_PRINCIPAL,
        surfaceTint: Colors.transparent,
      );

  final texte = _texte();
  const formeBouton = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(TOK_RADIUS_XL)),
  );
  // Boutons d'action : 56 dp de haut, libellé en graisse 600 (DEC-124).
  const tailleBouton = Size(TOK_SPACE_XXXL, TOK_SPACE_XXXL + TOK_SPACE_SM);
  const tailleIcone = Size(TOK_SPACE_XXXL, TOK_SPACE_XXXL);
  final libelleBouton = TOK_TYPO_UI_LG.copyWith(fontWeight: FontWeight.w600);
  const margeBouton = EdgeInsets.symmetric(horizontal: TOK_SPACE_LG);

  return ThemeData(
    colorScheme: couleurs,
    scaffoldBackgroundColor: TOK_COLOR_FOND_PRINCIPAL,
    textTheme: texte,
    // Pas de halo d'encre Material : le retour au toucher passe par la
    // couleur de l'état pressé, plus sobre (revue `apple-design`).
    splashFactory: NoSplash.splashFactory,
    dividerTheme: DividerThemeData(
      color: TOK_COLOR_TEXTE_PRINCIPAL.withValues(
        alpha: TOK_OPACITY_SEPARATEUR,
      ),
      thickness: 1,
      space: TOK_SPACE_LG,
    ),
    iconTheme: const IconThemeData(
      color: TOK_COLOR_TEXTE_PRINCIPAL,
      size: TOK_SPACE_XL,
    ),

    // En-tête de navigation (planche « headers ») : titre Playfair centré,
    // fond du parchemin de l'écran, sans ombre au repos.
    appBarTheme: AppBarTheme(
      backgroundColor: TOK_COLOR_FOND_PRINCIPAL,
      foregroundColor: TOK_COLOR_TEXTE_PRINCIPAL,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: TOK_TYPO_DISPLAY_SM.copyWith(
        color: TOK_COLOR_TEXTE_PRINCIPAL,
      ),
      systemOverlayStyle: SystemUiOverlayStyle.dark,
    ),

    // Coquille (planche « shell ») : parchemin foncé, section active en
    // terracotta, les autres en sable, sans pastille derrière l'icône.
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: TOK_COLOR_FOND_SECONDAIRE,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Colors.transparent,
      // Ni pastille ni halo au survol ou au toucher (revue `apple-design`).
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      elevation: 0,
      height: TOK_SPACE_XXXL + TOK_SPACE_LG,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      // Contrastes (DEC-113) : section inactive en brun doux (7,1:1),
      // libellé actif en brique (5,6:1), icône active en terracotta (3,6:1).
      iconTheme: WidgetStateProperty.resolveWith(
        (etats) => IconThemeData(
          size: TOK_SPACE_XL,
          color: etats.contains(WidgetState.selected)
              ? TOK_COLOR_PRIMARY
              : TOK_COLOR_TEXTE_SECONDAIRE,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (etats) => TOK_TYPO_UI_XS.copyWith(
          color: etats.contains(WidgetState.selected)
              ? TOK_COLOR_PRIMARY_FONCE
              : TOK_COLOR_TEXTE_SECONDAIRE,
        ),
      ),
    ),

    // Boutons (planche « boutons ») : plein terracotta, brique quand on
    // appuie ; contour terracotta ; texte terracotta. Cible de 48 dp.
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(tailleBouton),
        padding: const WidgetStatePropertyAll(margeBouton),
        shape: const WidgetStatePropertyAll(formeBouton),
        textStyle: WidgetStatePropertyAll(libelleBouton),
        elevation: const WidgetStatePropertyAll(0),
        backgroundColor: WidgetStateProperty.resolveWith(
          (etats) => etats.contains(WidgetState.disabled)
              ? TOK_COLOR_TEXTE_TERTIAIRE
              : etats.contains(WidgetState.pressed)
              ? TOK_COLOR_PRIMARY_FONCE
              : TOK_COLOR_PRIMARY,
        ),
        foregroundColor: const WidgetStatePropertyAll(TOK_COLOR_BLANC_NARRATIF),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(tailleBouton),
        padding: const WidgetStatePropertyAll(margeBouton),
        shape: const WidgetStatePropertyAll(formeBouton),
        textStyle: WidgetStatePropertyAll(libelleBouton),
        foregroundColor: WidgetStateProperty.resolveWith(
          (etats) => _couleurTexte(etats),
        ),
        side: WidgetStateProperty.resolveWith(
          (etats) => BorderSide(
            color: _couleurContour(etats),
            width: TOK_SPACE_XS / 2,
          ),
        ),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(tailleBouton),
        padding: const WidgetStatePropertyAll(margeBouton),
        shape: const WidgetStatePropertyAll(formeBouton),
        textStyle: WidgetStatePropertyAll(libelleBouton),
        foregroundColor: WidgetStateProperty.resolveWith(
          (etats) => _couleurTexte(etats),
        ),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
    ),

    // Boutons ronds (retour, fermer) : disque parchemin foncé, icône encre.
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(tailleIcone),
        foregroundColor: const WidgetStatePropertyAll(
          TOK_COLOR_TEXTE_PRINCIPAL,
        ),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
    ),

    // Chips (planche « chips ») : pilule parchemin foncé, texte Inter.
    chipTheme: ChipThemeData(
      backgroundColor: TOK_COLOR_FOND_SECONDAIRE,
      selectedColor: TOK_COLOR_PRIMARY,
      labelStyle: TOK_TYPO_UI_MD.copyWith(color: TOK_COLOR_TEXTE_PRINCIPAL),
      secondaryLabelStyle: TOK_TYPO_UI_MD.copyWith(
        color: TOK_COLOR_BLANC_NARRATIF,
      ),
      side: BorderSide.none,
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(
        horizontal: TOK_SPACE_SM,
        vertical: TOK_SPACE_XS,
      ),
      showCheckmark: false,
    ),

    // Feuilles du bas (planche « shell ») : parchemin, poignée, coins de 24.
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: TOK_COLOR_FOND_PRINCIPAL,
      surfaceTintColor: Colors.transparent,
      modalBarrierColor: TOK_COLOR_OVERLAY_SOMBRE,
      showDragHandle: true,
      dragHandleColor: TOK_COLOR_TEXTE_TERTIAIRE,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(TOK_RADIUS_XXXL),
        ),
      ),
    ),

    // Dialogues de confirmation : parchemin, titre Playfair, texte Lora.
    dialogTheme: DialogThemeData(
      backgroundColor: TOK_COLOR_FOND_PRINCIPAL,
      surfaceTintColor: Colors.transparent,
      barrierColor: TOK_COLOR_OVERLAY_SOMBRE,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(TOK_RADIUS_XXL)),
      ),
      titleTextStyle: TOK_TYPO_DISPLAY_MD.copyWith(
        color: TOK_COLOR_TEXTE_PRINCIPAL,
      ),
      contentTextStyle: TOK_TYPO_BODY_MD.copyWith(
        color: TOK_COLOR_TEXTE_SECONDAIRE,
      ),
    ),

    // Messages éphémères (planche « messages ») : carte blanc chaud qui
    // flotte au-dessus du contenu, action en terracotta.
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: TOK_COLOR_BLANC_NARRATIF,
      contentTextStyle: TOK_TYPO_BODY_MD.copyWith(
        color: TOK_COLOR_TEXTE_PRINCIPAL,
      ),
      actionTextColor: TOK_COLOR_PRIMARY,
      elevation: 2,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(TOK_RADIUS_LG)),
      ),
    ),

    cardTheme: const CardThemeData(
      color: TOK_COLOR_BLANC_NARRATIF,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(TOK_RADIUS_XXL)),
      ),
    ),
    listTileTheme: ListTileThemeData(
      titleTextStyle: TOK_TYPO_UI_LG.copyWith(color: TOK_COLOR_TEXTE_PRINCIPAL),
      subtitleTextStyle: TOK_TYPO_UI_SM.copyWith(
        color: TOK_COLOR_TEXTE_SECONDAIRE,
      ),
      iconColor: TOK_COLOR_TEXTE_SECONDAIRE,
      minTileHeight: TOK_SPACE_XXXL,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: TOK_COLOR_PRIMARY,
      linearTrackColor: TOK_COLOR_FOND_TERTIAIRE,
    ),
  );
}

/// Texte d'un bouton à contour ou texte : brique, 6,4:1 sur parchemin
/// (la terracotta n'y fait que 4,1:1, DEC-113).
Color _couleurTexte(Set<WidgetState> etats) =>
    etats.contains(WidgetState.disabled)
    ? TOK_COLOR_TEXTE_SECONDAIRE
    : TOK_COLOR_PRIMARY_FONCE;

Color _couleurContour(Set<WidgetState> etats) =>
    etats.contains(WidgetState.disabled)
    ? TOK_COLOR_TEXTE_TERTIAIRE
    : etats.contains(WidgetState.pressed)
    ? TOK_COLOR_PRIMARY_FONCE
    : TOK_COLOR_PRIMARY;

/// Les tokens typographiques rangés dans les rôles de Material : titres en
/// Playfair, interface en Inter (TOKENS.md, « Échelle typographique »).
TextTheme _texte() {
  TextStyle encre(TextStyle s) => s.copyWith(color: TOK_COLOR_TEXTE_PRINCIPAL);
  TextStyle brun(TextStyle s) => s.copyWith(color: TOK_COLOR_TEXTE_SECONDAIRE);
  return TextTheme(
    displayLarge: encre(TOK_TYPO_DISPLAY_XL),
    displayMedium: encre(TOK_TYPO_DISPLAY_LG),
    displaySmall: encre(TOK_TYPO_DISPLAY_MD),
    headlineLarge: encre(TOK_TYPO_DISPLAY_LG),
    headlineMedium: encre(TOK_TYPO_DISPLAY_MD),
    headlineSmall: encre(TOK_TYPO_DISPLAY_SM),
    titleLarge: encre(TOK_TYPO_DISPLAY_SM),
    titleMedium: encre(TOK_TYPO_UI_LG),
    titleSmall: encre(TOK_TYPO_UI_MD),
    bodyLarge: encre(TOK_TYPO_UI_LG),
    bodyMedium: encre(TOK_TYPO_UI_MD),
    bodySmall: brun(TOK_TYPO_UI_SM),
    labelLarge: encre(TOK_TYPO_UI_LG),
    labelMedium: encre(TOK_TYPO_UI_MD),
    labelSmall: brun(TOK_TYPO_UI_XS),
  );
}

/// Licences OFL des polices embarquées, affichées dans la page des licences
/// de l'app (obligation de la licence quand on redistribue la police).
void enregistrerLicencesPolices() {
  LicenseRegistry.addLicense(() async* {
    for (final (famille, fichier) in const [
      ('Playfair Display', 'OFL-PlayfairDisplay.txt'),
      ('Lora', 'OFL-Lora.txt'),
      ('Inter', 'OFL-Inter.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([
        famille,
      ], await rootBundle.loadString('assets/fonts/$fichier'));
    }
  });
}
