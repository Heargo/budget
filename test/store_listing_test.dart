import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

// The limits of the Play Store listing (docs/dev/play-store.md), on `store/`.

/// Width, height and color type of a PNG (6: with alpha, 2: without).
({int width, int height, int color}) _png(File file) {
  final header = ByteData.sublistView(file.readAsBytesSync(), 0, 26);
  expect(header.getUint32(0), 0x89504e47, reason: '${file.path}: not a PNG');
  expect(header.getUint8(24), 8, reason: '${file.path}: bits per channel');
  return (
    width: header.getUint32(16),
    height: header.getUint32(20),
    color: header.getUint8(25),
  );
}

void main() {
  for (final language in ['fr-FR', 'en-US']) {
    test('$language: texts within the limits', () {
      const limits = {
        'title.txt': 30,
        'short-description.txt': 80,
        'full-description.txt': 4000,
      };
      for (final MapEntry(key: name, value: max) in limits.entries) {
        final text = File('store/$language/$name').readAsStringSync().trim();
        expect(text, isNotEmpty);
        expect(text.length, lessThanOrEqualTo(max), reason: name);
      }
    });

    test('$language: 2 to 8 screenshots, in the accepted sizes', () {
      final shots = Directory('store/$language')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.png'))
          .toList();
      expect(shots.length, inInclusiveRange(2, 8));
      for (final shot in shots) {
        final (:width, :height, :color) = _png(shot);
        expect(color, 2, reason: '${shot.path}: alpha channel');
        expect(width, inInclusiveRange(320, 3840), reason: shot.path);
        expect(height, inInclusiveRange(320, 3840), reason: shot.path);
        expect(height / width, lessThanOrEqualTo(2.3), reason: shot.path);
        expect(shot.lengthSync(), lessThan(8 * 1024 * 1024));
      }
    });
  }

  test('icon 512 x 512 with alpha, feature graphic 1024 x 500 without', () {
    final icon = File('store/images/icon.png');
    expect(_png(icon), (width: 512, height: 512, color: 6));
    expect(icon.lengthSync(), lessThanOrEqualTo(1024 * 1024));
    expect(_png(File('store/images/feature.png')), (
      width: 1024,
      height: 500,
      color: 2,
    ));
  });
}
