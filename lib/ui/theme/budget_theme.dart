import 'package:material_ui/material_ui.dart';

import 'palettes.dart';

/// Material 3 theme of the mockup, built from a [Palette].
abstract final class BudgetTheme {
  /// Poppins is bundled in `assets/fonts/` once the TTF files are dropped in;
  /// until then the system font is used.
  static const fontFamily = 'Poppins';
  static const _fallback = ['Roboto', 'sans-serif'];

  static ThemeData of(Palette p) {
    final scheme = ColorScheme.fromSeed(
      seedColor: p.accent,
      brightness: Brightness.light,
    ).copyWith(primary: p.ink, onPrimary: p.card, surface: p.card);
    const pill = StadiumBorder();
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: fontFamily,
      fontFamilyFallback: _fallback,
      scaffoldBackgroundColor: p.bg,
      extensions: [p],
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.ink,
          foregroundColor: p.card,
          shape: pill,
          minimumSize: const Size(48, 48),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.ink,
          foregroundColor: p.card,
          shape: pill,
          minimumSize: const Size(48, 48),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.ink,
          shape: pill,
          minimumSize: const Size(48, 48),
        ),
      ),
    );
  }
}
