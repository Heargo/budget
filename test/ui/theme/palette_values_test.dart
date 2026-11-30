import 'dart:math' as math;

import 'package:budget/domain/model/color_ref.dart';
import 'package:budget/ui/theme/palettes.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

List<Color> _colors(List<int> rgb) => [
  for (final c in rgb) Color(0xFF000000 | c),
];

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
  expect(p.bg, Color(0xFF000000 | bg));
  expect(p.a1, Color(0xFF000000 | a1));
  expect(p.a2, Color(0xFF000000 | a2));
  expect(p.a3, Color(0xFF000000 | a3));
  expect(p.accent, Color(0xFF000000 | accent));
  expect(p.soft, Color(0xFF000000 | soft));
  expect(p.categoryColors, hasLength(16));
  expect(p.categoryColors, _colors(categories));
}

// Category colours of the previous release (8 each), kept as literals.
const _oldCategories = <PaletteId, List<int>>{
  PaletteId.pastel: [
    0xE3D8F6, 0xCDE8DF, 0xFBE2C4, 0xF7D4DE, //
    0xD3E4F7, 0xF3EDC2, 0xD9EEC9, 0xE6E1DA,
  ],
  PaletteId.ocean: [
    0xD3E3F8, 0xCBECEA, 0xE4E0F8, 0xD6F0F7, //
    0xDDE6EE, 0xE2F1DB, 0xF2E3EC, 0xF6ECD5,
  ],
  PaletteId.sunset: [
    0xF9D6CE, 0xFCE8C2, 0xE7DAF3, 0xF8D9E6, //
    0xFBE0C9, 0xE5E9CF, 0xD8E6F0, 0xF1DCD3,
  ],
  PaletteId.sage: [
    0xDAE6CF, 0xF0E5CC, 0xD0E2E6, 0xE8DCCB, //
    0xDDE3F0, 0xEAE2D3, 0xD5EADF, 0xF0D9D3,
  ],
};

double _luminance(Color c) {
  double lin(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
}

double _contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  test('Pastel values', () {
    _expectPalette(
      Palettes.pastel,
      bg: 0xF4F3F7,
      a1: 0xDBCDF3,
      a2: 0xCDF3E5,
      a3: 0xF3E0CD,
      accent: 0x8251D6,
      soft: 0xF0EBFA,
      categories: [
        0xDBCDF3, 0xCDF3E5, 0xF3E0CD, 0xF3CDD7, //
        0xCDE0F3, 0xF3EECD, 0xDAF3CD, 0xE7E0DA,
        0xCDEDF3, 0xF3CDF3, 0xF3D4CD, 0xCDF3D4,
        0xCDD2F3, 0xECF3CD, 0xF3CDE5, 0xDDDBE6,
      ],
    );
  });

  test('Ocean values', () {
    _expectPalette(
      Palettes.ocean,
      bg: 0xF3F5F7,
      a1: 0xCDDEF3,
      a2: 0xCDF3F0,
      a3: 0xD1CDF3,
      accent: 0x2F68DA,
      soft: 0xEBF0FA,
      categories: [
        0xCDDEF3, 0xCDF3F0, 0xD1CDF3, 0xCDEAF3, //
        0xDAE0E7, 0xD4F3CD, 0xF3CDE0, 0xF3E8CD,
        0xCDF3DA, 0xE7CDF3, 0xCDF3E7, 0xF3D7CD,
        0xCDD2F3, 0xF3F2CD, 0xF3CDF3, 0xDBE4E6,
      ],
    );
  });

  test('Sunset values', () {
    _expectPalette(
      Palettes.sunset,
      bg: 0xF7F4F3,
      a1: 0xF3D5CD,
      a2: 0xF3E7CD,
      a3: 0xE3CDF3,
      accent: 0xDA572F,
      soft: 0xFAEEEB,
      categories: [
        0xF3D5CD, 0xF3E7CD, 0xE3CDF3, 0xF3CDDA, //
        0xF3DFCD, 0xEEF3CD, 0xCDE4F3, 0xE7DEDA,
        0xF3CDCD, 0xF3CDF3, 0xF3F0CD, 0xCDF3F3,
        0xD4CDF3, 0xCDF3CD, 0xF3CDE7, 0xE6E2DB,
      ],
    );
  });

  test('Sage values', () {
    _expectPalette(
      Palettes.sage,
      bg: 0xF4F7F3,
      a1: 0xDDF3CD,
      a2: 0xF3E8CD,
      a3: 0xCDEBF3,
      accent: 0x519438,
      soft: 0xEFFAEB,
      categories: [
        0xDDF3CD, 0xF3E8CD, 0xCDEBF3, 0xF3E0CD, //
        0xCDD7F3, 0xE7E3DA, 0xCDF3E0, 0xF3D2CD,
        0xEDF3CD, 0xE0CDF3, 0xCDF3F3, 0xF3CDDA,
        0xCDF3CD, 0xCDE0F3, 0xF3F0CD, 0xE0E6DB,
      ],
    );
  });

  test('the first 8 colours keep their hue (within 12 degrees)', () {
    for (final id in PaletteId.values) {
      final now = Palettes.of(id).categoryColors;
      final old = _oldCategories[id]!;
      expect(now, hasLength(16), reason: id.name);
      for (var i = 0; i < 8; i++) {
        final before = HSLColor.fromColor(Color(0xFF000000 | old[i]));
        final after = HSLColor.fromColor(now[i]);
        // Greys have no meaningful hue.
        if (before.saturation < 0.15 || after.saturation < 0.15) continue;
        final gap = (before.hue - after.hue).abs();
        expect(
          math.min(gap, 360 - gap),
          lessThanOrEqualTo(12),
          reason: '${id.name} #$i',
        );
      }
    }
  });

  test('ink on each of the 16 colours of each palette is at least 7:1', () {
    for (final id in PaletteId.values) {
      final p = Palettes.of(id);
      expect(p.categoryColors, hasLength(16), reason: id.name);
      for (final (i, c) in p.categoryColors.indexed) {
        expect(
          _contrast(p.ink, c),
          greaterThanOrEqualTo(7),
          reason: '${id.name} #$i',
        );
      }
    }
  });

  test('ColorRef.palette(15) resolves to the 16th colour', () {
    const p = Palettes.pastel;
    expect(p.resolve(const ColorRef.palette(3)), const Color(0xFFF3CDD7));
    expect(p.resolve(const ColorRef.palette(15)), const Color(0xFFDDDBE6));
    expect(p.resolve(const ColorRef.palette(16)), const Color(0xFFDBCDF3));
  });
}
