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

  /// Bank transaction not entered in the app: icon and neutral circle.
  Color get unentered => const Color(0xFFB5600B);
  Color get unenteredCircle => const Color(0xFFEDEDF0);

  /// Quiet icons (link mark of a linked bank transaction).
  Color get iconMuted => const Color(0xFF8A8A92);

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
    bg: Color(0xFFF4F3F7),
    a1: Color(0xFFDBCDF3),
    a2: Color(0xFFCDF3E5),
    a3: Color(0xFFF3E0CD),
    accent: Color(0xFF8251D6),
    soft: Color(0xFFF0EBFA),
    categoryColors: [
      Color(0xFFDBCDF3),
      Color(0xFFCDF3E5),
      Color(0xFFF3E0CD),
      Color(0xFFF3CDD7),
      Color(0xFFCDE0F3),
      Color(0xFFF3EECD),
      Color(0xFFDAF3CD),
      Color(0xFFE7E0DA),
      Color(0xFFCDEDF3),
      Color(0xFFF3CDF3),
      Color(0xFFF3D4CD),
      Color(0xFFCDF3D4),
      Color(0xFFCDD2F3),
      Color(0xFFECF3CD),
      Color(0xFFF3CDE5),
      Color(0xFFDDDBE6),
    ],
  );

  static const ocean = Palette(
    bg: Color(0xFFF3F5F7),
    a1: Color(0xFFCDDEF3),
    a2: Color(0xFFCDF3F0),
    a3: Color(0xFFD1CDF3),
    accent: Color(0xFF2F68DA),
    soft: Color(0xFFEBF0FA),
    categoryColors: [
      Color(0xFFCDDEF3),
      Color(0xFFCDF3F0),
      Color(0xFFD1CDF3),
      Color(0xFFCDEAF3),
      Color(0xFFDAE0E7),
      Color(0xFFD4F3CD),
      Color(0xFFF3CDE0),
      Color(0xFFF3E8CD),
      Color(0xFFCDF3DA),
      Color(0xFFE7CDF3),
      Color(0xFFCDF3E7),
      Color(0xFFF3D7CD),
      Color(0xFFCDD2F3),
      Color(0xFFF3F2CD),
      Color(0xFFF3CDF3),
      Color(0xFFDBE4E6),
    ],
  );

  static const sunset = Palette(
    bg: Color(0xFFF7F4F3),
    a1: Color(0xFFF3D5CD),
    a2: Color(0xFFF3E7CD),
    a3: Color(0xFFE3CDF3),
    accent: Color(0xFFDA572F),
    soft: Color(0xFFFAEEEB),
    categoryColors: [
      Color(0xFFF3D5CD),
      Color(0xFFF3E7CD),
      Color(0xFFE3CDF3),
      Color(0xFFF3CDDA),
      Color(0xFFF3DFCD),
      Color(0xFFEEF3CD),
      Color(0xFFCDE4F3),
      Color(0xFFE7DEDA),
      Color(0xFFF3CDCD),
      Color(0xFFF3CDF3),
      Color(0xFFF3F0CD),
      Color(0xFFCDF3F3),
      Color(0xFFD4CDF3),
      Color(0xFFCDF3CD),
      Color(0xFFF3CDE7),
      Color(0xFFE6E2DB),
    ],
  );

  static const sage = Palette(
    bg: Color(0xFFF4F7F3),
    a1: Color(0xFFDDF3CD),
    a2: Color(0xFFF3E8CD),
    a3: Color(0xFFCDEBF3),
    accent: Color(0xFF519438),
    soft: Color(0xFFEFFAEB),
    categoryColors: [
      Color(0xFFDDF3CD),
      Color(0xFFF3E8CD),
      Color(0xFFCDEBF3),
      Color(0xFFF3E0CD),
      Color(0xFFCDD7F3),
      Color(0xFFE7E3DA),
      Color(0xFFCDF3E0),
      Color(0xFFF3D2CD),
      Color(0xFFEDF3CD),
      Color(0xFFE0CDF3),
      Color(0xFFCDF3F3),
      Color(0xFFF3CDDA),
      Color(0xFFCDF3CD),
      Color(0xFFCDE0F3),
      Color(0xFFF3F0CD),
      Color(0xFFE0E6DB),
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
