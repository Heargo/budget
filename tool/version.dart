import 'dart:io';

import 'src/version.dart';

/// `just version`: writes the version computed from `main` in `pubspec.yaml`,
/// with the build number that follows the last release tag, and in `appVersion`,
/// and commits it on `develop`. `just version-check` (`--check`):
/// checks `HEAD` without writing anything.
///
/// Usage: version [--check] [--base <ref>] [--no-fetch]
///   --base      ref to compare with (default: origin/main)
///   --no-fetch  does not fetch `main` and the tags from origin first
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
        '--tags',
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

List<String> _lines(String out) =>
    out.split('\n').where((l) => l.isNotEmpty).toList();

/// Titles of the commits of `base..HEAD`, merge commits left out.
List<String> _titles(String base) =>
    _lines(_git(['log', '--no-merges', '--format=%s', '$base..HEAD']));

String _fileAt(String ref, String path) => _git(['show', '$ref:$path']);

/// `version+build` of a `pubspec.yaml`.
String _full(String yaml) => '${pubspecVersion(yaml)}+${pubspecBuild(yaml)}';

/// The release tags the build number follows: all of them, or, when `HEAD` is
/// itself released (release.yml), those of the versions before it.
Iterable<String> _previousReleases() {
  final released = _lines(
    _git(['tag', '--points-at', 'HEAD']),
  ).where(isReleaseTag).toList()..sort(compareReleases);
  final all = _lines(_git(['tag', '--list', 'v*'])).where(isReleaseTag);
  if (released.isEmpty) return all;
  return all.where((tag) => compareReleases(tag, released.first) < 0);
}

/// The version expected on `HEAD`, build number included. Without a commit since
/// [base] there is nothing to publish: the one of [base], even if just tagged.
String _expected(String base, List<String> titles) {
  final yaml = _fileAt(base, _pubspec);
  if (titles.isEmpty) return _full(yaml);
  final build = nextBuild([
    for (final tag in _previousReleases())
      pubspecBuild(_fileAt('refs/tags/$tag', _pubspec)),
  ]);
  return '${nextVersion(pubspecVersion(yaml), titles)}+$build';
}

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
  final expected = _expected(base, _titles(base));
  final number = expected.split('+').first;
  final yaml = File(_pubspec).readAsStringSync();
  final source = File(_backup).readAsStringSync();
  if (_full(yaml) == expected && appVersionOf(source) == number) {
    stdout.writeln('✓ Version $expected : rien à changer.');
    return;
  }
  File(_pubspec).writeAsStringSync(withPubspecVersion(yaml, expected));
  File(_backup).writeAsStringSync(withAppVersion(source, number));
  _git(['add', _pubspec, _backup]);
  _git(['commit', '-q', '-m', 'chore: version $number']);
  stdout.writeln('✓ Version $expected, commitée.');
}

void _check(String base) {
  final baseVersion = pubspecVersion(_fileAt(base, _pubspec));
  final titles = _titles(base);
  final expected = _expected(base, titles);
  final version = _full(_fileAt('HEAD', _pubspec));
  final appVersion = appVersionOf(_fileAt('HEAD', _backup));
  final errors = [
    if (version != expected)
      '$_pubspec : version $version, attendue $expected. '
          'Lancer « just version » sur develop.',
    if (appVersion != version.split('+').first)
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
    stdout.writeln(
      '✓ Version $expected, conforme aux commits depuis $base et au dernier tag.',
    );
    return;
  }
  errors.forEach(_fail);
}
