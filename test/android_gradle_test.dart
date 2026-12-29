import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Reads the Gradle file only: what Gradle makes of it is checked by real builds.

/// The body of the first `header {` block of [source], braces excluded.
String _block(String source, RegExp header) {
  final match = header.firstMatch(source);
  expect(match, isNotNull, reason: 'no "${header.pattern}" block');
  var depth = 1;
  for (var i = match!.end; i < source.length; i++) {
    if (source[i] == '{') depth++;
    if (source[i] == '}') depth--;
    if (depth == 0) return source.substring(match.end, i);
  }
  fail('unclosed "${header.pattern}" block');
}

/// `manifestPlaceholders["appLabel"] = "x"` or `mapOf("appLabel" to "x")`.
RegExp _appLabel(String name) =>
    RegExp('"appLabel"\\s*(\\]\\s*=|to)\\s*"$name"');

void main() {
  final gradle = File('android/app/build.gradle.kts').readAsStringSync();

  test('the application id is fr.heargo.budget, the Kotlin namespace is '
      'unchanged', () {
    expect(gradle, contains('applicationId = "fr.heargo.budget"'));
    expect(gradle, isNot(contains('dev.budget.app')));
    expect(gradle, contains('namespace = "dev.budget.budget"'));
  });

  test('the debug build has its own id and name', () {
    final buildTypes = _block(gradle, RegExp(r'\bbuildTypes\s*\{'));
    final debug = _block(
      buildTypes,
      RegExp(r'(\bdebug|getByName\("debug"\))\s*\{'),
    );

    expect(debug, contains('applicationIdSuffix = ".debug"'));
    expect(debug, matches(_appLabel('Budget debug')));
    expect(gradle, matches(_appLabel('Budget')));
    expect('applicationIdSuffix'.allMatches(gradle), hasLength(1));
  });
}
