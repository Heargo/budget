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

  // mDNS discovery of the other phone (ADR 0008).
  test('the main manifest lets the app receive multicast packets', () {
    expect(
      manifest,
      matches(
        RegExp(
          r'<uses-permission\s+android:name='
          r'"android\.permission\.CHANGE_WIFI_MULTICAST_STATE"\s*/>',
        ),
      ),
    );
  });

  test('the bank callback intent filter is still declared', () {
    expect(manifest, contains('android:scheme="dev.budget.app"'));
    expect(manifest, contains('android:host="bank-callback"'));
  });
}
