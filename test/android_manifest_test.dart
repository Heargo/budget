import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final manifest = File('android/app/src/main/AndroidManifest.xml')
      .readAsStringSync();

  test('the main manifest declares the INTERNET permission', () {
    expect(
      manifest,
      matches(
        RegExp(
          r'<uses-permission\s+android:name="android\.permission\.INTERNET"\s*/>',
        ),
      ),
    );
  });

  test('the bank callback intent filter is still declared', () {
    expect(manifest, contains('android:scheme="dev.budget.app"'));
    expect(manifest, contains('android:host="bank-callback"'));
  });
}
