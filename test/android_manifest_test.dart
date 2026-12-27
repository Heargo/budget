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

  // Each build type listens on its own id: debug never takes the return of the
  // release app.
  test('the bank callback scheme is the application id of the build', () {
    expect(manifest, contains(r'android:scheme="${applicationId}"'));
    expect(manifest, contains('android:host="bank-callback"'));
    expect(manifest, isNot(contains('dev.budget.app')));
  });

  test('the app name comes from the build type', () {
    expect(manifest, contains(r'android:label="${appLabel}"'));
  });
}
