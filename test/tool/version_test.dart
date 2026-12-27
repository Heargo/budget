import 'package:flutter_test/flutter_test.dart';

import '../../tool/src/version.dart';

// Version computed from commit titles (.scratch/release/spec.md, Version): pure
// functions.

void main() {
  group('nextVersion', () {
    test(
      'fix, refactor, test, docs, chore, build, ci, perf, Revert: patch',
      () {
        for (final title in [
          'fix: a',
          'fix(sync): a',
          'refactor: a',
          'test(stats): a',
          'docs(release): a',
          'chore: version 1.4.2',
          'build(android): a',
          'ci: a',
          'perf(db): a',
          'Revert "feat(sync): a"',
        ]) {
          expect(nextVersion('1.4.2', [title]), '1.4.3', reason: title);
        }
      },
    );

    test('one feat among fixes: minor, patch back to 0', () {
      expect(
        nextVersion('1.4.2', ['fix: a', 'feat(sync): b', 'fix: c']),
        '1.5.0',
      );
      expect(nextVersion('1.4.2', ['feat: a']), '1.5.0');
    });

    test('a "!" on any type: major, the rest back to 0', () {
      for (final title in [
        'feat!: a',
        'feat(sharing)!: a',
        'fix(x)!: a',
        'chore!: a',
      ]) {
        expect(
          nextVersion('1.4.2', ['feat: b', title, 'fix: c']),
          '2.0.0',
          reason: title,
        );
      }
    });

    test('no commit since main: unchanged', () {
      expect(nextVersion('1.4.2', []), '1.4.2');
    });

    test('main in 0.x: 1.0.0 whatever the titles', () {
      for (final title in ['fix: a', 'feat: a', 'feat!: a', 'an old title']) {
        expect(nextVersion('0.1.0', [title]), '1.0.0', reason: title);
      }
    });
  });

  group('invalidTitles', () {
    test('accepts every type, with or without scope and "!", and Revert', () {
      expect(
        invalidTitles([
          'feat: a',
          'feat(joint-account): a',
          'feat!: a',
          'fix(x)!: a',
          'refactor: a',
          'test: a',
          'docs: a',
          'chore: version 1.4.2',
          'build(android): a',
          'ci: a',
          'perf: a',
          'Revert "an old title"',
        ]),
        isEmpty,
      );
    });

    test('returns the titles out of format', () {
      const bad = [
        'an old title',
        'style: a',
        'breaking: a',
        'Feat: a',
        'feat a',
        'feat:a',
        'feat: ',
        'feat!(x): a',
      ];
      expect(invalidTitles(['fix: ok', ...bad]), bad);
    });
  });

  group('pubspec', () {
    const yaml =
        'name: budget\n'
        '# app version\n'
        'version: 0.1.0+1\n'
        '\n'
        'environment:\n'
        '  sdk: ^3.14.0\n';

    test('pubspecVersion reads the version without "+build"', () {
      expect(pubspecVersion(yaml), '0.1.0');
      expect(pubspecVersion('name: budget\nversion: 12.3.45\n'), '12.3.45');
    });

    test('pubspecBuild reads the number after "+", 0 without it', () {
      expect(pubspecBuild(yaml), 1);
      expect(pubspecBuild('version: 12.3.45+678\n'), 678);
      expect(pubspecBuild('version: 12.3.45\n'), 0);
    });

    test('withPubspecVersion writes it with "+build", keeps the rest', () {
      expect(
        withPubspecVersion(yaml, '1.0.0+2'),
        'name: budget\n'
        '# app version\n'
        'version: 1.0.0+2\n'
        '\n'
        'environment:\n'
        '  sdk: ^3.14.0\n',
      );
    });
  });

  group('release tags', () {
    test('vX.Y.Z only', () {
      expect(isReleaseTag('v1.12.0'), isTrue);
      for (final tag in ['build-5', '1.0.0', 'v1.0', 'v1.0.0-rc1', 'v01.0.0']) {
        expect(isReleaseTag(tag), isFalse, reason: tag);
      }
    });

    test('are ordered by version, not by text', () {
      expect(compareReleases('v1.9.0', 'v1.10.0'), isNegative);
      expect(compareReleases('v2.0.0', 'v1.10.3'), isPositive);
      expect(compareReleases('v1.2.3', 'v1.2.3'), 0);
    });

    test('nextBuild: one more than the highest tagged, 1 to start', () {
      expect(nextBuild([]), 1);
      expect(nextBuild([1]), 2);
      expect(nextBuild([3, 7, 5]), 8);
    });
  });

  group('appVersion', () {
    const source =
        "import 'dart:convert';\n"
        '\n'
        '/// Version of the app written in the file.\n'
        "const appVersion = '0.1.0';\n"
        '\n'
        'String write() => appVersion;\n';

    test('appVersionOf reads the constant', () {
      expect(appVersionOf(source), '0.1.0');
    });

    test('withAppVersion rewrites the constant only', () {
      expect(
        withAppVersion(source, '1.12.0'),
        "import 'dart:convert';\n"
        '\n'
        '/// Version of the app written in the file.\n'
        "const appVersion = '1.12.0';\n"
        '\n'
        'String write() => appVersion;\n',
      );
    });
  });
}
