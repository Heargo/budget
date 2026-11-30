import 'package:material_ui/material_ui.dart';

import '../../domain/model/color_ref.dart';
import '../../domain/palette_id.dart';

export '../../domain/palette_id.dart';

/// Colors of one palette plus the colors shared by all of them.
///
/// Registered as a [ThemeExtension]; read it with `context.palette`.
@immutable
class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.bg,
    required this.a1,
    required this.a2,
    required this.a3,
    required this.accent,
    required this.soft,
    required this.categoryColors,
  });

  final Color bg;
  final Color a1;
  final Color a2;
  final Color a3;
  final Color accent;
  final Color soft;
  final List<Color> categoryColors;

  /// The colour a [ColorRef] designates in this palette.
  Color resolve(ColorRef ref) {
    final custom = ref.argb;
    if (custom != null) return Color(custom);
    return categoryColors[ref.paletteIndex! % categoryColors.length];
  }

  // Shared by every palette.
  Color get ink => const Color(0xFF141416);
  Color get card => const Color(0xFFFFFFFF);
  Color get textSecondary => const Color(0xFF66666E);

  /// Hairlines, gauge tracks and neutral chips on a white card.
  Color get line => const Color(0xFFEFEFF2);

  /// Outline of secondary buttons.
  Color get outline => const Color(0xFFD5D5DB);

  /// Grab handle of bottom sheets.
  Color get handle => const Color(0xFFCFCFD5);

  /// Small explanatory notes.
  Color get textMuted => const Color(0xFF55555D);

  Color get positive => const Color(0xFF1F7A55);

  /// Error and warning text.
  Color get negative => const Color(0xFFB8322B);

  /// "3-month average" series of the cumulative chart.
  Color get seriesAverage => const Color(0xFFD9731F);

  /// Budget overrun: gauge fill and status chip, with white text.
  Color get danger => const Color(0xFFB42318);

  @override
  Palette copyWith({
    Color? bg,
    Color? a1,
    Color? a2,
    Color? a3,
    Color? accent,
    Color? soft,
    List<Color>? categoryColors,
  }) => Palette(
    bg: bg ?? this.bg,
    a1: a1 ?? this.a1,
    a2: a2 ?? this.a2,
    a3: a3 ?? this.a3,
    accent: accent ?? this.accent,
    soft: soft ?? this.soft,
    categoryColors: categoryColors ?? this.categoryColors,
  );

  @override
  Palette lerp(ThemeExtension<Palette>? other, double t) {
    if (other is! Palette) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return Palette(
      bg: mix(bg, other.bg),
      a1: mix(a1, other.a1),
      a2: mix(a2, other.a2),
      a3: mix(a3, other.a3),
      accent: mix(accent, other.accent),
      soft: mix(soft, other.soft),
      categoryColors: [
        for (var i = 0; i < categoryColors.length; i++)
          mix(categoryColors[i], other.categoryColors[i]),
      ],
    );
  }
}

/// The four palettes of the mockup.
abstract final class Palettes {
  static const pastel = Palette(
    bg: Color(0xFFF2F2F4),
    a1: Color(0xFFE3D8F6),
    a2: Color(0xFFCDE8DF),
    a3: Color(0xFFFBE2C4),
    accent: Color(0xFF9F7AE0),
    soft: Color(0xFFF1ECFA),
    categoryColors: [
      Color(0xFFE3D8F6),
      Color(0xFFCDE8DF),
      Color(0xFFFBE2C4),
      Color(0xFFF7D4DE),
      Color(0xFFD3E4F7),
      Color(0xFFF3EDC2),
      Color(0xFFD9EEC9),
      Color(0xFFE6E1DA),
    ],
  );

  static const ocean = Palette(
    bg: Color(0xFFF0F3F7),
    a1: Color(0xFFD3E3F8),
    a2: Color(0xFFCBECEA),
    a3: Color(0xFFE4E0F8),
    accent: Color(0xFF4E7FE0),
    soft: Color(0xFFE9F1FC),
    categoryColors: [
      Color(0xFFD3E3F8),
      Color(0xFFCBECEA),
      Color(0xFFE4E0F8),
      Color(0xFFD6F0F7),
      Color(0xFFDDE6EE),
      Color(0xFFE2F1DB),
      Color(0xFFF2E3EC),
      Color(0xFFF6ECD5),
    ],
  );

  static const sunset = Palette(
    bg: Color(0xFFF6F2F0),
    a1: Color(0xFFF9D6CE),
    a2: Color(0xFFFCE8C2),
    a3: Color(0xFFE7DAF3),
    accent: Color(0xFFE0704F),
    soft: Color(0xFFFCEEEA),
    categoryColors: [
      Color(0xFFF9D6CE),
      Color(0xFFFCE8C2),
      Color(0xFFE7DAF3),
      Color(0xFFF8D9E6),
      Color(0xFFFBE0C9),
      Color(0xFFE5E9CF),
      Color(0xFFD8E6F0),
      Color(0xFFF1DCD3),
    ],
  );

  static const sage = Palette(
    bg: Color(0xFFF1F3EE),
    a1: Color(0xFFDAE6CF),
    a2: Color(0xFFF0E5CC),
    a3: Color(0xFFD0E2E6),
    accent: Color(0xFF5E8E4A),
    soft: Color(0xFFECF2E6),
    categoryColors: [
      Color(0xFFDAE6CF),
      Color(0xFFF0E5CC),
      Color(0xFFD0E2E6),
      Color(0xFFE8DCCB),
      Color(0xFFDDE3F0),
      Color(0xFFEAE2D3),
      Color(0xFFD5EADF),
      Color(0xFFF0D9D3),
    ],
  );

  static Palette of(PaletteId id) => switch (id) {
    PaletteId.pastel => pastel,
    PaletteId.ocean => ocean,
    PaletteId.sunset => sunset,
    PaletteId.sage => sage,
  };
}

extension PaletteContext on BuildContext {
  /// The current palette (see `BudgetTheme`).
  Palette get palette => Theme.of(this).extension<Palette>()!;
}

/// Series colours of the charts (donut slices), cycled by rank: dark enough
/// to tell neighbours apart on a white card.
List<Color> chartSeriesColors(Palette p) => [
  p.ink,
  p.accent,
  const Color(0xFF7A7A83),
  const Color(0xFFB9B9C0),
  p.a1,
  p.a2,
  p.a3,
];
