import 'dart:io';

import 'package:budget/application/backup.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('pubspec.yaml has no "+N" and appVersion is its version', () {
    final line = File('pubspec.yaml')
        .readAsLinesSync()
        .singleWhere((l) => l.startsWith('version:'));
    expect(line, matches(RegExp(r'^version: \d+\.\d+\.\d+$')));
    expect(line, 'version: $appVersion');
  });
}
