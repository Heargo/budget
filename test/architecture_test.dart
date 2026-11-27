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

final _screenDir = RegExp(r'^lib/ui/screens/([^/]+)/');

/// Returns the imports of a screen file that reach another screen's folder
/// (docs/dev/rules.md), except the entry screen `add/add_screen.dart`.
/// [path] is the file path relative to the project root, `/`-separated.
List<String> crossScreenImports(String path, String source) {
  final own = _screenDir.firstMatch(path)?.group(1);
  if (own == null) return [];
  final offenders = <String>[];
  for (final m in _importLine.allMatches(source)) {
    final uri = m.group(1)!;
    if (uri.startsWith('dart:')) continue;
    final String target;
    if (uri.startsWith('package:budget/')) {
      target = 'lib/${uri.substring('package:budget/'.length)}';
    } else if (uri.startsWith('package:')) {
      continue;
    } else {
      target = Uri.parse(path).resolve(uri).path;
    }
    final other = _screenDir.firstMatch(target)?.group(1);
    if (other == null || other == own) continue;
    if (target == 'lib/ui/screens/add/add_screen.dart') continue;
    offenders.add(uri);
  }
  return offenders;
}

void main() {
  test('the cross-screen checker flags other screens but not add_screen', () {
    const source = '''
import '../add/add_screen.dart';
import '../add/new_category_sheet.dart';
import 'package:budget/ui/screens/stats/stats_screen.dart';
import 'package:budget/ui/screens/accounts/other.dart';
import 'package:budget/ui/widgets/card.dart';
import 'sibling.dart';
import '../../widgets/pill.dart';
''';
    expect(crossScreenImports('lib/ui/screens/accounts/a.dart', source), [
      '../add/new_category_sheet.dart',
      'package:budget/ui/screens/stats/stats_screen.dart',
    ]);
    expect(
      crossScreenImports('lib/ui/screens/add/add_screen.dart', source),
      isNot(contains('../add/new_category_sheet.dart')),
    );
  });

  test('a screen folder imports no other screen folder, except for '
      'navigating to add/add_screen.dart', () {
    final dir = Directory('lib/ui/screens');
    if (!dir.existsSync()) return;
    final offenders = <String, List<String>>{};
    for (final f in dir.listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      final bad = crossScreenImports(f.path, f.readAsStringSync());
      if (bad.isNotEmpty) offenders[f.path] = bad;
    }
    expect(offenders, isEmpty);
  });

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
