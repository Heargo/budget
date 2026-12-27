import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// `scripts/build-number.sh`, copied into a throwaway git repository and run
// from its root. Never in this repository, no network.

/// The machine's git configuration and the inherited `GIT_*` are left out.
Map<String, String> _env(Directory root) => {
  for (final MapEntry(:key, :value) in Platform.environment.entries)
    if (!key.startsWith('GIT_')) key: value,
  'GIT_CONFIG_GLOBAL': '/dev/null',
  'GIT_CONFIG_NOSYSTEM': '1',
  'GIT_CEILING_DIRECTORIES': root.path,
};

ProcessResult _run(
  Directory root,
  String dir,
  String executable,
  List<String> args,
) => Process.runSync(
  executable,
  args,
  workingDirectory: dir,
  environment: _env(root),
  includeParentEnvironment: false,
);

void _git(Directory root, String dir, List<String> args) {
  final r = _run(root, dir, 'git', args);
  expect(r.exitCode, 0, reason: 'git ${args.join(' ')}: ${r.stderr}');
}

Directory _tempRoot() {
  final root = Directory.systemTemp.createTempSync('budget_build_number');
  addTearDown(() => root.deleteSync(recursive: true));
  return root;
}

/// A repository with three commits on `main`.
String _repository(Directory root) {
  final dir = '${root.path}/repo';
  _git(root, root.path, ['init', '-q', '-b', 'main', 'repo']);
  _git(root, dir, ['config', 'user.name', 'Dev']);
  _git(root, dir, ['config', 'user.email', 'dev@example.invalid']);
  for (final title in ['one', 'two', 'three']) {
    _git(root, dir, ['commit', '-q', '--allow-empty', '-m', title]);
  }
  return dir;
}

ProcessResult _buildNumber(Directory root, String dir) {
  Directory('$dir/scripts').createSync();
  File('scripts/build-number.sh').copySync('$dir/scripts/build-number.sh');
  return _run(root, dir, 'bash', ['scripts/build-number.sh']);
}

/// Code 1, a message on stderr, and nothing a recipe could take for a number.
void _expectRefused(ProcessResult r) {
  expect(r.exitCode, 1, reason: '${r.stdout}${r.stderr}');
  expect('${r.stdout}', isEmpty);
  expect('${r.stderr}'.trim(), isNotEmpty);
}

void main() {
  test('writes the number of commits of HEAD, merged ones included', () {
    final root = _tempRoot();
    final repo = _repository(root);

    var r = _buildNumber(root, repo);
    expect(r.exitCode, 0, reason: '${r.stderr}');
    expect('${r.stdout}', '3\n');

    _git(root, repo, ['checkout', '-q', '-b', 'side']);
    _git(root, repo, ['commit', '-q', '--allow-empty', '-m', 'four']);
    _git(root, repo, ['checkout', '-q', 'main']);
    _git(root, repo, ['merge', '-q', '--no-ff', '-m', 'five', 'side']);

    r = _buildNumber(root, repo);
    expect(r.exitCode, 0, reason: '${r.stderr}');
    expect('${r.stdout}', '5\n');
  });

  test('fails on a shallow clone', () {
    final root = _tempRoot();
    final repo = _repository(root);
    _git(root, root.path, [
      'clone',
      '-q',
      '--depth',
      '1',
      'file://$repo',
      'shallow',
    ]);

    _expectRefused(_buildNumber(root, '${root.path}/shallow'));
  });

  test('fails outside a git repository', () {
    final root = _tempRoot();
    final dir = Directory('${root.path}/plain')..createSync();

    _expectRefused(_buildNumber(root, dir.path));
  });
}
