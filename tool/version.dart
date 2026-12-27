import 'dart:io';

import 'src/version.dart';

/// `just version`: writes the version computed from `main` in `pubspec.yaml` and
/// `appVersion`, and commits it on `develop`. `just version-check` (`--check`):
/// checks `HEAD` without writing anything.
///
/// Usage: version [--check] [--base <ref>] [--no-fetch]
///   --base      ref to compare with (default: origin/main)
///   --no-fetch  does not fetch `main` from origin first
const _pubspec = 'pubspec.yaml';
const _backup = 'lib/application/backup.dart';

void main(List<String> args) {
  var check = false;
  var fetch = true;
  var base = 'origin/main';
  for (var i = 0; i < args.length; i++) {
    if (args[i] == '--check') {
      check = true;
    } else if (args[i] == '--no-fetch') {
      fetch = false;
    } else if (args[i] == '--base' && i + 1 < args.length) {
      base = args[++i];
    } else {
      stderr.writeln('usage : version [--check] [--base <réf>] [--no-fetch]');
      exitCode = 64;
      return;
    }
  }
  try {
    Directory.current = _git(['rev-parse', '--show-toplevel']).trim();
    if (!check) _requireCleanDevelop();
    // Explicit refspec: origin/main does not necessarily exist in CI.
    if (fetch) {
      _git([
        'fetch',
        '-q',
        'origin',
        '+refs/heads/main:refs/remotes/origin/main',
      ]);
    }
    check ? _check(base) : _write(base);
  } on _Failure catch (e) {
    _fail(e.message);
  } on FormatException catch (e) {
    _fail(e.message);
  } on FileSystemException catch (e) {
    _fail('${e.path} : ${e.message}');
  }
}

void _fail(String message) {
  stderr.writeln('✗ $message');
  exitCode = 1;
}

class _Failure implements Exception {
  const _Failure(this.message);

  final String message;
}

String _git(List<String> args) {
  final r = Process.runSync('git', args);
  if (r.exitCode != 0) {
    throw _Failure(
      'git ${args.join(' ')} : ${'${r.stderr}${r.stdout}'.trim()}',
    );
  }
  return '${r.stdout}';
}

/// Titles of the commits of `base..HEAD`, merge commits left out.
List<String> _titles(String base) =>
    _git(['log', '--no-merges', '--format=%s', '$base..HEAD'])
        .split('\n')
        .where((l) => l.isNotEmpty)
        .toList();

String _fileAt(String ref, String path) => _git(['show', '$ref:$path']);

void _requireCleanDevelop() {
  final branch = _git(['rev-parse', '--abbrev-ref', 'HEAD']).trim();
  if (branch != 'develop') {
    throw _Failure(
      'La version se pose sur develop (branche actuelle : $branch).',
    );
  }
  if (_git(['status', '--porcelain']).isNotEmpty) {
    throw const _Failure(
      'Arbre de travail non propre : commiter les changements avant '
      '« just version ».',
    );
  }
}

void _write(String base) {
  final expected = nextVersion(
    pubspecVersion(_fileAt(base, _pubspec)),
    _titles(base),
  );
  final yaml = File(_pubspec).readAsStringSync();
  final source = File(_backup).readAsStringSync();
  if (pubspecVersion(yaml) == expected && appVersionOf(source) == expected) {
    stdout.writeln('✓ Version $expected : rien à changer.');
    return;
  }
  File(_pubspec).writeAsStringSync(withPubspecVersion(yaml, expected));
  File(_backup).writeAsStringSync(withAppVersion(source, expected));
  _git(['add', _pubspec, _backup]);
  _git(['commit', '-q', '-m', 'chore: version $expected']);
  stdout.writeln('✓ Version $expected, commitée.');
}

void _check(String base) {
  final baseVersion = pubspecVersion(_fileAt(base, _pubspec));
  final titles = _titles(base);
  final expected = nextVersion(baseVersion, titles);
  final version = pubspecVersion(_fileAt('HEAD', _pubspec));
  final appVersion = appVersionOf(_fileAt('HEAD', _backup));
  final errors = [
    if (version != expected)
      '$_pubspec : version $version, attendue $expected. '
          'Lancer « just version » sur develop.',
    if (appVersion != version)
      '$_backup : appVersion $appVersion, différente de la version $version '
          'du pubspec. Lancer « just version » sur develop.',
    if (!beforeFirstRelease(baseVersion))
      for (final title in invalidTitles(titles))
        'Titre de commit hors format : « $title », attendu '
            '« type(scope)!: résumé » (scope et « ! » facultatifs ; types : '
            '${commitTypes.join(', ')}). Le reformuler (git rebase), puis '
            'lancer « just version ».',
  ];
  if (errors.isEmpty) {
    stdout.writeln('✓ Version $expected, conforme aux commits depuis $base.');
    return;
  }
  errors.forEach(_fail);
}
