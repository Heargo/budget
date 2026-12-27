import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// `tool/version.dart` (just version, just version-check), run in a throwaway git
// repository with a local bare remote. Never in this repository, no network.

const _pubspecPath = 'pubspec.yaml';
const _backupPath = 'lib/application/backup.dart';

final _script = File('tool/version.dart').absolute.path;

final _dart = switch (Platform.environment['FLUTTER_ROOT']) {
  final root? => '$root/bin/dart',
  null => 'dart',
};

/// The machine's git configuration and the inherited `GIT_*` are left out.
final Map<String, String> _env = {
  for (final MapEntry(:key, :value) in Platform.environment.entries)
    if (!key.startsWith('GIT_')) key: value,
  'GIT_CONFIG_GLOBAL': '/dev/null',
  'GIT_CONFIG_NOSYSTEM': '1',
};

String _pubspec(String version) =>
    'name: budget\nversion: $version\nenvironment:\n  sdk: ^3.14.0\n';

String _backup(String version) => "const appVersion = '$version';\n";

ProcessResult _run(String dir, String executable, List<String> args) =>
    Process.runSync(
      executable,
      args,
      workingDirectory: dir,
      environment: _env,
      includeParentEnvironment: false,
    );

String _gitIn(String dir, List<String> args) {
  final r = _run(dir, 'git', args);
  expect(r.exitCode, 0, reason: 'git ${args.join(' ')}: ${r.stderr}');
  return '${r.stdout}'.trim();
}

/// A `work` repository on `develop`, cloned from a bare remote whose `main` is
/// at version [main], with a release tag of that version from 1.0.0 on.
class _Sandbox {
  _Sandbox({String main = '1.4.2+7'}) {
    root = Directory.systemTemp.createTempSync('budget_version');
    addTearDown(() => root.deleteSync(recursive: true));
    _gitIn(root.path, ['init', '-q', '--bare', '-b', 'main', 'remote.git']);
    work = clone('work');
    git(['checkout', '-q', '-b', 'main']);
    versions(main);
    commit('chore: start');
    git(['push', '-q', 'origin', 'main']);
    if (!main.startsWith('0.')) tag('v${main.split('+').first}');
    git(['checkout', '-q', '-b', 'develop']);
  }

  late final Directory root;
  late final String work;

  String clone(String name) {
    _gitIn(root.path, ['clone', '-q', 'remote.git', name]);
    final dir = '${root.path}/$name';
    _gitIn(dir, ['config', 'user.name', 'Dev']);
    _gitIn(dir, ['config', 'user.email', 'dev@example.invalid']);
    return dir;
  }

  String git(List<String> args) => _gitIn(work, args);

  void write(String path, String content) => File('$work/$path')
    ..createSync(recursive: true)
    ..writeAsStringSync(content);

  String read(String path) => File('$work/$path').readAsStringSync();

  /// [version] with its "+N", which `appVersion` does not have.
  void versions(String version) {
    write(_pubspecPath, _pubspec(version));
    write(_backupPath, _backup(version.split('+').first));
  }

  /// Commits everything pending under [title] (empty commit if nothing is).
  void commit(String title) {
    git(['add', '-A']);
    git(['commit', '-q', '--allow-empty', '-m', title]);
  }

  void tag(String name) {
    git(['tag', name]);
    git(['push', '-q', 'origin', name]);
  }

  String head() => git(['rev-parse', 'HEAD']);

  void expectVersion(String version) {
    expect(read(_pubspecPath), _pubspec(version));
    expect(read(_backupPath), _backup(version.split('+').first));
  }

  ProcessResult version([List<String> args = const []]) =>
      _run(work, _dart, ['run', _script, ...args]);

  ProcessResult check() => version(['--check']);
}

String _output(ProcessResult r) => '${r.stdout}${r.stderr}';

void _expectOk(ProcessResult r) => expect(r.exitCode, 0, reason: _output(r));

/// Refused with code 1 and a message holding every one of [mentions].
void _expectRefused(ProcessResult r, List<String> mentions) {
  expect(r.exitCode, 1, reason: _output(r));
  for (final text in mentions) {
    expect(_output(r), contains(text));
  }
}

void main() {
  group('just version', () {
    test('writes both files and commits "chore: version X.Y.Z", from the '
        'version of main; run again, changes nothing', () {
      final s = _Sandbox();
      var head = s.head();
      _expectOk(s.version());
      expect(s.head(), head, reason: 'no commit since main');
      s.expectVersion('1.4.2+7');

      s.commit('fix(x): a');
      _expectOk(s.version());
      s.expectVersion('1.4.3+8');
      expect(s.git(['log', '-1', '--format=%s']), 'chore: version 1.4.3');
      expect(
        s.git(['show', '--name-only', '--format=', 'HEAD']).split('\n'),
        unorderedEquals([_pubspecPath, _backupPath]),
      );
      expect(s.git(['status', '--porcelain']), isEmpty);

      head = s.head();
      _expectOk(s.version());
      expect(s.head(), head, reason: 'run again');

      s.commit('feat: b');
      _expectOk(s.version());
      s.expectVersion('1.5.0+8');
      expect(s.git(['log', '-1', '--format=%s']), 'chore: version 1.5.0');
    });

    test('main in 0.1.0+1, no release tag: 1.0.0+1', () {
      final s = _Sandbox(main: '0.1.0+1');
      s.commit('an old title');
      _expectOk(s.version());
      s.expectVersion('1.0.0+1');
    });

    test('fetches main before computing; --no-fetch keeps the local one; '
        '--base counts from that ref', () {
      final s = _Sandbox();
      s.commit('fix: a');
      // main moves on the remote, from another clone.
      final other = s.clone('other');
      File('$other/$_pubspecPath').writeAsStringSync(_pubspec('1.5.0+7'));
      File('$other/$_backupPath').writeAsStringSync(_backup('1.5.0'));
      _gitIn(other, ['commit', '-q', '-am', 'chore: version 1.5.0']);
      _gitIn(other, ['push', '-q', 'origin', 'main']);

      _expectOk(s.version(['--no-fetch']));
      s.expectVersion('1.4.3+8');
      _expectOk(s.version());
      s.expectVersion('1.5.1+8');

      s.git(['branch', 'base', 'HEAD']);
      s.commit('feat: b');
      _expectOk(s.version(['--base', 'base', '--no-fetch']));
      s.expectVersion('1.6.0+8');
    });

    test('refused outside develop or on a dirty tree, nothing written', () {
      final s = _Sandbox();
      s.commit('fix: a');
      s.git(['checkout', '-q', '-b', 'other']);
      var head = s.head();
      _expectRefused(s.version(), ['develop']);
      expect(s.head(), head);
      s.expectVersion('1.4.2+7');
      expect(s.git(['status', '--porcelain']), isEmpty);

      s.git(['checkout', '-q', 'develop']);
      s.git(['merge', '-q', 'other']);
      s.write('draft.txt', 'x\n');
      head = s.head();
      final r = s.version();
      expect(r.exitCode, 1, reason: _output(r));
      expect('${r.stderr}', matches(RegExp('commit|propre')));
      expect(s.head(), head);
      s.expectVersion('1.4.2+7');
    });
  });

  group('build number', () {
    test('one more at each release tag, however many commits; other tags do '
        'not count', () {
      final s = _Sandbox();
      s.tag('build-90');
      s.commit('fix: a');
      _expectOk(s.version());
      s.expectVersion('1.4.3+8');
      s.commit('feat: b');
      s.commit('feat: c');
      _expectOk(s.version());
      s.expectVersion('1.5.0+8');

      // Released from another clone: the tag is fetched.
      s.git(['checkout', '-q', 'main']);
      s.git(['merge', '-q', '--no-ff', '-m', 'Merge develop', 'develop']);
      s.git(['push', '-q', 'origin', 'main']);
      s.tag('v1.5.0');
      s.git(['tag', '-d', 'v1.5.0']);
      s.git(['checkout', '-q', 'develop']);
      s.commit('fix: d');
      _expectOk(s.version());
      s.expectVersion('1.5.1+9');
      _expectOk(s.check());
    });

    test('a number that does not follow the tags is refused', () {
      final s = _Sandbox();
      s.commit('fix: a');
      for (final wrong in ['1.4.3+7', '1.4.3+9', '1.4.3']) {
        s.versions(wrong);
        s.commit('chore: version $wrong');
        _expectRefused(s.check(), ['1.4.3+8', 'just version']);
      }
    });

    test('as in release.yml, the tag being published does not count itself, '
        'nor the later ones', () {
      final s = _Sandbox();
      s.commit('feat: a');
      _expectOk(s.version());
      s.git(['checkout', '-q', 'main']);
      s.git(['merge', '-q', '--no-ff', '-m', 'Merge develop', 'develop']);
      s.tag('v1.5.0');
      final released = s.head();
      ProcessResult check() =>
          s.version(['--check', '--no-fetch', '--base', 'HEAD^1']);
      _expectOk(check());

      s.versions('1.6.0+9');
      s.commit('chore: version 1.6.0');
      s.tag('v1.6.0');
      s.git(['checkout', '-q', '--detach', released]);
      _expectOk(check());
    });
  });

  group('just version-check', () {
    test('expected version, with merge and Revert commits, detached HEAD as in '
        'CI: passes and writes nothing', () {
      final s = _Sandbox();
      s.git(['checkout', '-q', '-b', 'side']);
      s.commit('feat: b');
      s.git(['checkout', '-q', 'develop']);
      s.git(['merge', '-q', '--no-ff', '-m', "Merge branch 'side'", 'side']);
      s.commit('Revert "feat: c"');
      s.versions('1.5.0+8');
      s.commit('chore: version 1.5.0');
      s.git(['checkout', '-q', '--detach']);
      final head = s.head();

      _expectOk(s.check());
      _expectOk(s.version(['--check', '--base', 'main', '--no-fetch']));
      expect(s.head(), head);
      expect(s.git(['status', '--porcelain']), isEmpty);
    });

    test(
      'fails on an unexpected version, a different appVersion or a title out '
      'of format, saying what to do',
      () {
        final s = _Sandbox();
        s.commit('fix: a');
        final head = s.head();
        _expectRefused(s.check(), ['1.4.3+8', 'just version']);
        expect(s.head(), head, reason: '--check commits nothing');
        s.expectVersion('1.4.2+7');

        s.write(_pubspecPath, _pubspec('1.4.3+8'));
        s.commit('chore: pubspec only');
        _expectRefused(s.check(), ['appVersion', 'just version']);

        s.write(_backupPath, _backup('1.4.3'));
        s.commit('chore: version 1.4.3');
        _expectOk(s.check());

        s.commit('fix something');
        _expectRefused(s.check(), ['fix something', 'type(scope)']);
      },
    );

    test('main in 0.x: 1.0.0 expected, old titles not checked', () {
      final s = _Sandbox(main: '0.1.0+1');
      s.commit('an old title');
      s.versions('0.1.1+1');
      s.commit('chore: version 0.1.1');
      _expectRefused(s.check(), ['1.0.0', 'just version']);
      s.versions('1.0.0+1');
      s.commit('chore: version 1.0.0');
      _expectOk(s.check());
    });
  });
}
