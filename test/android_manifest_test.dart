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

  // docs/privacy/: the data stays on the phone. A new phone is set up from the
  // backup of the app, not from the one of Android.
  test('Android backs nothing up, neither to the cloud nor to a new phone', () {
    expect(manifest, contains('android:allowBackup="false"'));
    expect(
      manifest,
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
    );

    final rules = File('android/app/src/main/res/xml/data_extraction_rules.xml')
        .readAsStringSync();
    expect(rules, isNot(contains('<include')));
    for (final section in ['cloud-backup', 'device-transfer']) {
      final body = RegExp(
        '<$section>(.*?)</$section>',
        dotAll: true,
      ).firstMatch(rules)?[1];
      expect(body, isNotNull, reason: section);
      for (final domain in [
        'root',
        'file',
        'database',
        'sharedpref',
        'external',
        'device_root',
        'device_file',
        'device_database',
        'device_sharedpref',
      ]) {
        expect(
          body,
          contains('<exclude domain="$domain" path="." />'),
          reason: '$section: $domain',
        );
      }
    }
  });
}
