import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// The script of `docs/bank-callback/index.html`, run by node on a stubbed
// browser. The page serves the installed app (dev.budget.app) and the new one
// until the old one is uninstalled.

const _androidAgent =
    'Mozilla/5.0 (Linux; Android 16; Pixel 9) AppleWebKit/537.36 '
    'Chrome/140.0 Mobile Safari/537.36';
const _desktopAgent =
    'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 Chrome/140.0';

const _old = 'dev.budget.app';
const _new = 'fr.heargo.budget';
const _uuid = '1b4e28ba-2fa1-41d2-883f-0016d3cca427';

/// Query string received, and the app it must open.
const _cases = <String, String>{
  '?code=abc&state=$_new.$_uuid': _new,
  '?state=$_new.$_uuid&code=abc': _new,
  '?error=access_denied&state=$_new.$_uuid': _new,
  // State of the installed app: no prefix.
  '?code=abc&state=$_uuid': _old,
  '?error=access_denied': _old,
  '?code=abc&state=': _old,
  // A debug build must never open the release app.
  '?code=abc&state=$_new.debug.$_uuid': _old,
  // Unknown or forged.
  '?code=abc&state=fr.evil.app.x': _old,
  '?code=abc&state=$_new': _old,
  '?code=abc&state=${_new}evil.$_uuid': _old,
  '?code=abc&state=evil.$_new.$_uuid': _old,
  '?code=$_new.$_uuid&state=$_uuid': _old,
  '?code=abc&state=;package=fr.evil.app;end': _old,
  '?code=abc&state=%3Bpackage%3Dfr.evil.app%3Bend': _old,
  '?code=abc&scheme=fr.evil.app&package=fr.evil.app': _old,
};

const _harness = r'''
const fs = require('fs');
const vm = require('vm');
const [page, search, userAgent] = process.argv.slice(1);
const script = fs.readFileSync(page, 'utf8').match(/<script>([\s\S]*?)<\/script>/)[1];
const elements = {};
const element = () => ({ setAttribute(name, value) { this[name] = value; } });
const opened = [];
const location = { search, replace: (url) => opened.push(url) };
vm.runInNewContext(script, {
  window: { location },
  location,
  navigator: { userAgent },
  document: { getElementById: (id) => (elements[id] ??= element()) },
  setTimeout: () => {},
  URL,
  URLSearchParams,
});
process.stdout.write(JSON.stringify({ button: elements.open.href, opened }));
''';

final String? _node = () {
  for (final dir in (Platform.environment['PATH'] ?? '').split(':')) {
    final file = File('$dir/node');
    if (file.existsSync()) return file.path;
  }
  return null;
}();

/// The link on the button, and the links the page opens by itself.
({String button, List<String> opened}) _load(String search, String userAgent) {
  final r = Process.runSync(_node!, [
    '-e',
    _harness,
    '--',
    File('docs/bank-callback/index.html').absolute.path,
    search,
    userAgent,
  ]);
  expect(r.exitCode, 0, reason: '${r.stderr}');
  final result = jsonDecode('${r.stdout}') as Map<String, dynamic>;
  return (
    button: result['button'] as String,
    opened: (result['opened'] as List).cast<String>(),
  );
}

void _expectTargets(String userAgent, String Function(String, String) target) {
  for (final MapEntry(key: search, value: app) in _cases.entries) {
    final page = _load(search, userAgent);
    final expected = target(app, search);
    expect(page.button, expected, reason: search);
    expect(page.opened, [expected], reason: search);
  }
  // Opened by hand, without a query: nothing is opened by itself.
  final bare = _load('', userAgent);
  expect(bare.button, target(_old, ''));
  expect(bare.opened, isEmpty);
}

void main() {
  final skip = _node == null ? 'node is not in the PATH' : null;

  test('on Android, the prefix of the state picks the app among two', () {
    _expectTargets(
      _androidAgent,
      (app, query) =>
          'intent://bank-callback$query#Intent;scheme=$app;package=$app;end',
    );
  }, skip: skip);

  test('elsewhere, the prefix of the state picks the scheme', () {
    _expectTargets(_desktopAgent, (app, query) => '$app://bank-callback$query');
  }, skip: skip);
}
