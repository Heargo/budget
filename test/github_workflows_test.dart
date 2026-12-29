import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

// The rules of a public repository (.scratch/release/spec.md, Publication), on
// every workflow and composite action. What GitHub makes of them is only seen
// on GitHub.

final _files = [
  for (final dir in ['.github/workflows', '.github/actions'])
    ...Directory(dir)
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.yml')),
];

YamlMap _load(String path) =>
    loadYaml(File(path).readAsStringSync()) as YamlMap;

/// Every `uses:` of [node].
Iterable<String> _uses(Object? node) sync* {
  if (node is YamlMap) {
    for (final MapEntry(:key, :value) in node.entries) {
      if (key == 'uses') yield value as String;
      yield* _uses(value);
    }
  } else if (node is YamlList) {
    for (final item in node) {
      yield* _uses(item);
    }
  }
}

void main() {
  test('third-party actions are pinned by commit, with the version beside', () {
    for (final file in _files) {
      for (final use in _uses(loadYaml(file.readAsStringSync()))) {
        if (use.startsWith('./')) continue;
        expect(use, matches(RegExp(r'^[\w.-]+/[\w./-]+@[0-9a-f]{40}$')));
        expect(
          file.readAsStringSync(),
          matches(RegExp('${RegExp.escape(use)} # v\\d+\\.\\d+\\.\\d+\\n')),
          reason: '${file.path}: $use',
        );
      }
    }
  });

  test('no pull_request_target, and read-only permissions by default', () {
    for (final file in _files.where((f) => f.path.contains('/workflows/'))) {
      final source = file.readAsStringSync();
      expect(source, isNot(contains('pull_request_target')));
      expect((loadYaml(source) as YamlMap)['permissions'], {
        'contents': 'read',
      }, reason: file.path);
    }
  });

  test('the Flutter version is written once', () {
    final versions = [
      for (final file in _files)
        for (final m in RegExp(
          r'flutter-version: (\S+)',
        ).allMatches(file.readAsStringSync()))
          m[1],
    ];
    expect(versions, hasLength(1));
  });

  group('check.yml', () {
    const path = '.github/workflows/check.yml';

    test('runs on pull requests and from the release, without any secret', () {
      final on = _load(path)['on'] as YamlMap;
      expect(on.keys, unorderedEquals(['pull_request', 'workflow_call']));
      expect((on['pull_request'] as YamlMap)['branches'], ['main', 'develop']);
      expect(File(path).readAsStringSync(), isNot(contains('secrets')));
    });

    test('version, lint, unit and end-to-end tests, side by side', () {
      final source = File(path).readAsStringSync();
      for (final recipe in [
        'just version-check',
        'just lint',
        'just test-summary',
        'just e2e-summary',
        'cmd/actionlint@v',
      ]) {
        expect(source, contains(recipe));
      }
      final jobs = _load(path)['jobs'] as YamlMap;
      for (final job in jobs.values) {
        expect((job as YamlMap).containsKey('needs'), isFalse);
        expect(job['timeout-minutes'], isNotNull);
      }
      final checkout =
          ((jobs['version'] as YamlMap)['steps'] as YamlList).first as YamlMap;
      expect((checkout['with'] as YamlMap)['fetch-depth'], 0);
      expect(
        (checkout['with'] as YamlMap)['ref'],
        contains('github.event.pull_request.head.sha'),
      );
    });
  });

  group('release.yml', () {
    const path = '.github/workflows/release.yml';
    final source = File(path).readAsStringSync();
    final jobs = _load(path)['jobs'] as YamlMap;
    final bundle = jobs['bundle'] as YamlMap;

    test('runs on version tags only', () {
      expect(_load(path)['on'], {
        'push': {
          'tags': ['v*.*.*'],
        },
      });
    });

    test('only the bundle job reads secrets, after the checks', () {
      final before = source.substring(0, source.indexOf('  bundle:'));
      expect(before, isNot(matches(RegExp(r'secrets\s*[.:\[]'))));
      final check = jobs['check'] as YamlMap;
      expect(check['needs'], 'tag');
      expect(check['uses'], './.github/workflows/check.yml');
      expect((check['with'] as YamlMap)['version-base'], 'HEAD^1');
      expect(
        before,
        contains(r'scripts/check-release-tag.sh "$GITHUB_REF_NAME"'),
      );
      expect(bundle['needs'], 'check');
      expect(bundle['environment'], 'production');
      expect(bundle.containsKey('permissions'), isFalse);
      expect(jobs.keys, ['tag', 'check', 'bundle']);
    });

    test('a secret only goes to the environment of the steps that use it', () {
      final steps = (bundle['steps'] as YamlList).cast<YamlMap>();
      expect(bundle.containsKey('env'), isFalse);
      final removal = steps.singleWhere((s) => '${s['run']}'.startsWith('rm '));
      expect(removal['if'], 'always()');
      for (final step in steps) {
        expect('${step['run']}', isNot(contains('secrets.')));
        expect('${step['with']}', isNot(contains('secrets.')));
      }
    });

    test('keeps the signed bundle as a plain .aab, and sends nothing', () {
      final uploads = (bundle['steps'] as YamlList)
          .cast<YamlMap>()
          .where((s) => '${s['uses']}'.startsWith('actions/upload-artifact@'))
          .map((s) => s['with'] as YamlMap);
      final aab = uploads.singleWhere((w) => w['archive'] == false);
      expect(aab['path'], r'${{ steps.bundle.outputs.aab }}');
      expect(aab['if-no-files-found'], 'error');
      expect(source, contains('check-aab-signature.sh'));
      expect(source, isNot(contains('upload-google-play')));
      expect(source, isNot(contains('id-token')));
    });
  });
}
