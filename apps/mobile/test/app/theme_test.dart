// Thème de l'app (#134) : les trois polices de la charte sont embarquées et
// le thème applique l'échelle typographique et les composants des maquettes.

import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/app/theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final theme = construireTheme();

  group('polices embarquées (TOKENS.md R6, hors ligne)', () {
    for (final fichier in [
      'PlayfairDisplay-Variable.ttf',
      'Lora-Variable.ttf',
      'Lora-Italic-Variable.ttf',
      'Inter-Variable.ttf',
    ]) {
      test(fichier, () async {
        final octets = await rootBundle.load('assets/fonts/$fichier');
        expect(octets.lengthInBytes, greaterThan(0));
      });
    }
  });

  test('les titres sont en Playfair, l’interface en Inter', () {
    final t = theme.textTheme;
    expect(t.displayLarge?.fontFamily, 'Playfair Display');
    expect(t.titleLarge?.fontFamily, 'Playfair Display');
    expect(t.bodyMedium?.fontFamily, 'Inter');
    expect(t.labelLarge?.fontFamily, 'Inter');
    expect(t.labelSmall?.fontSize, TOK_TYPO_UI_XS.fontSize);
  });

  test('aucun texte du thème sous 11 pt (minimum mobile)', () {
    final t = theme.textTheme;
    for (final style in [
      t.displayLarge,
      t.displayMedium,
      t.displaySmall,
      t.headlineLarge,
      t.headlineMedium,
      t.headlineSmall,
      t.titleLarge,
      t.titleMedium,
      t.titleSmall,
      t.bodyLarge,
      t.bodyMedium,
      t.bodySmall,
      t.labelLarge,
      t.labelMedium,
      t.labelSmall,
    ]) {
      expect(style?.fontSize, greaterThanOrEqualTo(11));
    }
  });

  test('la nav bar : parchemin foncé, contrastes suffisants (DEC-113)', () {
    final nav = theme.navigationBarTheme;
    expect(nav.backgroundColor, TOK_COLOR_FOND_SECONDAIRE);
    expect(nav.indicatorColor, Colors.transparent);
    final actif = {WidgetState.selected};
    expect(nav.iconTheme?.resolve(actif)?.color, TOK_COLOR_PRIMARY);
    expect(nav.iconTheme?.resolve({})?.color, TOK_COLOR_TEXTE_SECONDAIRE);
    expect(nav.labelTextStyle?.resolve(actif)?.color, TOK_COLOR_PRIMARY_FONCE);
    expect(nav.labelTextStyle?.resolve({})?.color, TOK_COLOR_TEXTE_SECONDAIRE);
  });

  test('bouton à contour : texte brique, contour terracotta (DEC-113)', () {
    final style = theme.outlinedButtonTheme.style!;
    expect(style.foregroundColor?.resolve({}), TOK_COLOR_PRIMARY_FONCE);
    expect(style.side?.resolve({})?.color, TOK_COLOR_PRIMARY);
    expect(
      theme.textButtonTheme.style!.foregroundColor?.resolve({}),
      TOK_COLOR_PRIMARY_FONCE,
    );
  });

  test('le bouton principal est terracotta, plus foncé quand on appuie', () {
    final style = theme.filledButtonTheme.style!;
    expect(style.backgroundColor?.resolve({}), TOK_COLOR_PRIMARY);
    expect(
      style.backgroundColor?.resolve({WidgetState.pressed}),
      TOK_COLOR_PRIMARY_FONCE,
    );
    expect(style.foregroundColor?.resolve({}), TOK_COLOR_BLANC_NARRATIF);
  });

  test('les en-têtes ont leur titre en Playfair, centré', () {
    expect(theme.appBarTheme.centerTitle, isTrue);
    expect(theme.appBarTheme.titleTextStyle?.fontFamily, 'Playfair Display');
  });
}
