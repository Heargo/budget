import 'package:budget/application/palette.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/ui/theme/palettes.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

List<Color> _colors(List<int> argb) => [for (final c in argb) Color(c)];

void _expectPalette(
  Palette p, {
  required int bg,
  required int a1,
  required int a2,
  required int a3,
  required int accent,
  required int soft,
  required List<int> categories,
}) {
  expect(p.bg, Color(bg));
  expect(p.a1, Color(a1));
  expect(p.a2, Color(a2));
  expect(p.a3, Color(a3));
  expect(p.accent, Color(accent));
  expect(p.soft, Color(soft));
  expect(p.categoryColors, _colors(categories));
  expect(p.categoryColors, hasLength(16));
  // Shared colors (same in every palette).
  expect(p.ink, const Color(0xFF141416));
  expect(p.card, const Color(0xFFFFFFFF));
  expect(p.textSecondary, const Color(0xFF66666E));
  expect(p.positive, const Color(0xFF1F7A55));
}

void main() {
  test('PaletteId lists the four palettes', () {
    expect(PaletteId.values.map((e) => e.name), [
      'pastel',
      'ocean',
      'sunset',
      'sage',
    ]);
  });

  test('Pastel palette values', () {
    _expectPalette(
      Palettes.pastel,
      bg: 0xFFF4F3F7,
      a1: 0xFFDBCDF3,
      a2: 0xFFCDF3E5,
      a3: 0xFFF3E0CD,
      accent: 0xFF8251D6,
      soft: 0xFFF0EBFA,
      categories: [
        0xFFDBCDF3, 0xFFCDF3E5, 0xFFF3E0CD, 0xFFF3CDD7, //
        0xFFCDE0F3, 0xFFF3EECD, 0xFFDAF3CD, 0xFFE7E0DA,
        0xFFCDEDF3, 0xFFF3CDF3, 0xFFF3D4CD, 0xFFCDF3D4,
        0xFFCDD2F3, 0xFFECF3CD, 0xFFF3CDE5, 0xFFDDDBE6,
      ],
    );
  });

  test('Ocean palette values', () {
    _expectPalette(
      Palettes.ocean,
      bg: 0xFFF3F5F7,
      a1: 0xFFCDDEF3,
      a2: 0xFFCDF3F0,
      a3: 0xFFD1CDF3,
      accent: 0xFF2F68DA,
      soft: 0xFFEBF0FA,
      categories: [
        0xFFCDDEF3, 0xFFCDF3F0, 0xFFD1CDF3, 0xFFCDEAF3, //
        0xFFDAE0E7, 0xFFD4F3CD, 0xFFF3CDE0, 0xFFF3E8CD,
        0xFFCDF3DA, 0xFFE7CDF3, 0xFFCDF3E7, 0xFFF3D7CD,
        0xFFCDD2F3, 0xFFF3F2CD, 0xFFF3CDF3, 0xFFDBE4E6,
      ],
    );
  });

  test('Sunset palette values', () {
    _expectPalette(
      Palettes.sunset,
      bg: 0xFFF7F4F3,
      a1: 0xFFF3D5CD,
      a2: 0xFFF3E7CD,
      a3: 0xFFE3CDF3,
      accent: 0xFFDA572F,
      soft: 0xFFFAEEEB,
      categories: [
        0xFFF3D5CD, 0xFFF3E7CD, 0xFFE3CDF3, 0xFFF3CDDA, //
        0xFFF3DFCD, 0xFFEEF3CD, 0xFFCDE4F3, 0xFFE7DEDA,
        0xFFF3CDCD, 0xFFF3CDF3, 0xFFF3F0CD, 0xFFCDF3F3,
        0xFFD4CDF3, 0xFFCDF3CD, 0xFFF3CDE7, 0xFFE6E2DB,
      ],
    );
  });

  test('Sage palette values', () {
    _expectPalette(
      Palettes.sage,
      bg: 0xFFF4F7F3,
      a1: 0xFFDDF3CD,
      a2: 0xFFF3E8CD,
      a3: 0xFFCDEBF3,
      accent: 0xFF519438,
      soft: 0xFFEFFAEB,
      categories: [
        0xFFDDF3CD, 0xFFF3E8CD, 0xFFCDEBF3, 0xFFF3E0CD, //
        0xFFCDD7F3, 0xFFE7E3DA, 0xFFCDF3E0, 0xFFF3D2CD,
        0xFFEDF3CD, 0xFFE0CDF3, 0xFFCDF3F3, 0xFFF3CDDA,
        0xFFCDF3CD, 0xFFCDE0F3, 0xFFF3F0CD, 0xFFE0E6DB,
      ],
    );
  });

  test('paletteProvider defaults to Pastel', () async {
    final db = await demoDatabase();
    addTearDown(db.close);
    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);

    expect(await container.read(paletteProvider.future), PaletteId.pastel);
  });

  test(
    'the chosen palette is read back from the database after a restart',
    () async {
      final db = await demoDatabase();
      addTearDown(db.close);
      ProviderContainer newContainer() {
        final c = ProviderContainer(
          overrides: [databaseProvider.overrideWithValue(db)],
        );
        addTearDown(c.dispose);
        return c;
      }

      final first = newContainer();
      await first.read(paletteProvider.future);
      await first.read(paletteProvider.notifier).select(PaletteId.sunset);
      expect(await first.read(paletteProvider.future), PaletteId.sunset);
      first.dispose();

      final second = newContainer();
      expect(await second.read(paletteProvider.future), PaletteId.sunset);
    },
  );
}
