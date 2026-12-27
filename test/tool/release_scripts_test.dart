import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// The guards of release.yml, run in throwaway folders: `check-release-tag.sh`
// on a git repository, `check-aab-signature.sh` on a jar signed by trial keys.

final _tagScript = File('scripts/check-release-tag.sh').absolute.path;
final _signatureScript = File('scripts/check-aab-signature.sh').absolute.path;

ProcessResult _run(
  String dir,
  String executable,
  List<String> args, {
  Map<String, String> env = const {},
}) => Process.runSync(
  executable,
  args,
  workingDirectory: dir,
  environment: {
    for (final MapEntry(:key, :value) in Platform.environment.entries)
      if (!key.startsWith('GIT_') && !key.startsWith('BUDGET_')) key: value,
    'GIT_CONFIG_GLOBAL': '/dev/null',
    'GIT_CONFIG_NOSYSTEM': '1',
    ...env,
  },
  includeParentEnvironment: false,
);

void _ok(ProcessResult r) =>
    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');

void _refused(ProcessResult r, String mention) {
  expect(r.exitCode, 1, reason: '${r.stdout}${r.stderr}');
  expect('${r.stderr}', contains(mention));
}

Directory _temp() {
  final dir = Directory.systemTemp.createTempSync('budget_release');
  addTearDown(() => dir.deleteSync(recursive: true));
  return dir;
}

void main() {
  test('the tag is the version, on the merge commit of main', () {
    final dir = _temp().path;
    void git(List<String> args) => _ok(_run(dir, 'git', args));
    ProcessResult check(String tag) => _run(dir, 'bash', [_tagScript, tag]);
    void version(String v) =>
        File('$dir/pubspec.yaml').writeAsStringSync('version: $v\n');

    git(['init', '-q', '-b', 'main']);
    git(['config', 'user.name', 'Dev']);
    git(['config', 'user.email', 'dev@example.invalid']);
    version('1.0.0');
    git(['add', '-A']);
    git(['commit', '-q', '-m', 'chore: start']);
    git(['checkout', '-q', '-b', 'develop']);
    version('1.1.0+2');
    git(['commit', '-q', '-am', 'feat: a']);
    git(['checkout', '-q', 'main']);
    git(['merge', '-q', '--no-ff', '-m', 'Merge develop', 'develop']);
    git(['update-ref', 'refs/remotes/origin/main', 'main']);

    _ok(check('v1.1.0'));
    _refused(check('v1.2.0'), '1.1.0');
    for (final bad in ['1.1.0', 'v1.1', 'v1.1.0-rc1', 'v01.1.0', '']) {
      _refused(check(bad), 'vX.Y.Z');
    }

    // In the history of main, but never its head.
    git(['checkout', '-q', '--detach', 'develop']);
    _refused(check('v1.1.0'), 'main');

    // Pushed straight on main: the version cannot be recomputed.
    git(['checkout', '-q', 'main']);
    git(['commit', '-q', '--allow-empty', '-m', 'fix: straight on main']);
    _refused(check('v1.1.0'), 'main');
    git(['update-ref', 'refs/remotes/origin/main', 'main']);
    _refused(check('v1.1.0'), 'merge');
  });

  final keytool = _run('.', 'bash', ['-c', 'command -v keytool jarsigner jar']);
  test('the bundle is signed by the release key', () {
    final dir = _temp().path;
    const password = 'trial-password';
    Map<String, String> key(String name) => {
      'BUDGET_KEYSTORE': '$dir/$name.jks',
      'BUDGET_KEYSTORE_PASSWORD': password,
      'BUDGET_KEY_ALIAS': 'trial',
      'BUDGET_KEY_PASSWORD': password,
    };
    for (final name in ['release', 'debug']) {
      _ok(
        _run(dir, 'keytool', [
          '-genkeypair',
          ...['-keystore', '$name.jks', '-storepass', password],
          ...['-alias', 'trial', '-keyalg', 'RSA', '-dname', 'CN=$name'],
        ]),
      );
    }
    File('$dir/a.txt').writeAsStringSync('a');
    _ok(_run(dir, 'jar', ['cf', 'app.aab', 'a.txt']));
    ProcessResult check(Map<String, String> env) =>
        _run(dir, 'bash', [_signatureScript, 'app.aab'], env: env);

    _refused(check(key('release')), 'not signed');
    _ok(
      _run(dir, 'jarsigner', [
        ...['-keystore', 'release.jks', '-storepass', password],
        'app.aab',
        'trial',
      ]),
    );
    final ok = check(key('release'));
    _ok(ok);
    expect('${ok.stdout}${ok.stderr}', isNot(contains(password)));
    _refused(check(key('debug')), 'another key');
    _refused(check(const {}), 'BUDGET_KEYSTORE');
  }, skip: keytool.exitCode == 0 ? null : 'no JDK in the PATH');
}
