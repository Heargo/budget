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
  expect(p.categoryColors, hasLength(8));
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
      bg: 0xFFF2F2F4,
      a1: 0xFFE3D8F6,
      a2: 0xFFCDE8DF,
      a3: 0xFFFBE2C4,
      accent: 0xFF9F7AE0,
      soft: 0xFFF1ECFA,
      categories: [
        0xFFE3D8F6, 0xFFCDE8DF, 0xFFFBE2C4, 0xFFF7D4DE, //
        0xFFD3E4F7, 0xFFF3EDC2, 0xFFD9EEC9, 0xFFE6E1DA,
      ],
    );
  });

  test('Ocean palette values', () {
    _expectPalette(
      Palettes.ocean,
      bg: 0xFFF0F3F7,
      a1: 0xFFD3E3F8,
      a2: 0xFFCBECEA,
      a3: 0xFFE4E0F8,
      accent: 0xFF4E7FE0,
      soft: 0xFFE9F1FC,
      categories: [
        0xFFD3E3F8, 0xFFCBECEA, 0xFFE4E0F8, 0xFFD6F0F7, //
        0xFFDDE6EE, 0xFFE2F1DB, 0xFFF2E3EC, 0xFFF6ECD5,
      ],
    );
  });

  test('Sunset palette values', () {
    _expectPalette(
      Palettes.sunset,
      bg: 0xFFF6F2F0,
      a1: 0xFFF9D6CE,
      a2: 0xFFFCE8C2,
      a3: 0xFFE7DAF3,
      accent: 0xFFE0704F,
      soft: 0xFFFCEEEA,
      categories: [
        0xFFF9D6CE, 0xFFFCE8C2, 0xFFE7DAF3, 0xFFF8D9E6, //
        0xFFFBE0C9, 0xFFE5E9CF, 0xFFD8E6F0, 0xFFF1DCD3,
      ],
    );
  });

  test('Sage palette values', () {
    _expectPalette(
      Palettes.sage,
      bg: 0xFFF1F3EE,
      a1: 0xFFDAE6CF,
      a2: 0xFFF0E5CC,
      a3: 0xFFD0E2E6,
      accent: 0xFF5E8E4A,
      soft: 0xFFECF2E6,
      categories: [
        0xFFDAE6CF, 0xFFF0E5CC, 0xFFD0E2E6, 0xFFE8DCCB, //
        0xFFDDE3F0, 0xFFEAE2D3, 0xFFD5EADF, 0xFFF0D9D3,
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
