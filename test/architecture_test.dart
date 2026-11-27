import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Imports that `lib/domain/` must never use (docs/dev/rules.md, Couches).
const _forbidden = [
  'package:flutter/',
  'package:material_ui/',
  'package:flutter_riverpod/',
  'package:drift',
  'package:http/',
  'package:budget/data/',
  'package:budget/application/',
  'package:budget/ui/',
  '/data/',
  '/application/',
  '/ui/',
];

final _importLine = RegExp(
  r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

/// Returns the forbidden imports of a domain source file.
List<String> forbiddenImports(String source) => [
  for (final m in _importLine.allMatches(source))
    if (_forbidden.any((f) => m.group(1)!.contains(f))) m.group(1)!,
];

void main() {
  test('the checker flags forbidden imports and keeps allowed ones', () {
    const source = '''
import 'dart:math';
import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:drift/drift.dart';
import '../data/db/database.dart';
import 'money.dart';
''';
    expect(forbiddenImports(source), [
      'package:flutter/foundation.dart',
      'package:drift/drift.dart',
      '../data/db/database.dart',
    ]);
  });

  test('lib/domain has no Flutter, I/O or upper-layer import', () {
    final dir = Directory('lib/domain');
    if (!dir.existsSync()) return;
    final offenders = <String, List<String>>{};
    for (final f in dir.listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      final bad = forbiddenImports(f.readAsStringSync());
      if (bad.isNotEmpty) offenders[f.path] = bad;
    }
    expect(offenders, isEmpty);
  });
}
