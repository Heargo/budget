/// Version `major.minor.patch` computed from commit titles
/// (docs/adr/0009-version-et-numero-de-build.md). Pure functions.
library;

/// The types of a `type(scope)!: summary` title.
const commitTypes = [
  'feat',
  'fix',
  'refactor',
  'test',
  'docs',
  'chore',
  'build',
  'ci',
  'perf',
];

final _title = RegExp(
  '^(${commitTypes.join('|')})'
  r'(\([^()]+\))?(!)?: [^ ]',
);

/// [base] is before the first release: 1.0.0 comes next, and the old titles are
/// not checked.
bool beforeFirstRelease(String base) => base.startsWith('0.');

/// The version that follows [base] (the one of `main`) with the commits
/// [titles]: the highest level wins. While [base] is in 0.x, always 1.0.0.
String nextVersion(String base, Iterable<String> titles) {
  if (beforeFirstRelease(base)) return '1.0.0';
  final [major, minor, patch] = base.split('.').map(int.parse).toList();
  if (titles.isEmpty) return base;
  final matches = titles.map(_title.firstMatch).nonNulls;
  if (matches.any((m) => m[3] != null)) return '${major + 1}.0.0';
  if (matches.any((m) => m[1] == 'feat')) return '$major.${minor + 1}.0';
  return '$major.$minor.${patch + 1}';
}

/// The titles out of format; the `Revert "…"` of git is accepted.
List<String> invalidTitles(Iterable<String> titles) => [
  for (final title in titles)
    if (!_title.hasMatch(title) && !title.startsWith('Revert "')) title,
];

final _pubspecLine = RegExp(
  r'^(version:[ \t]*)([^\s+#]+)(\+\S+)?',
  multiLine: true,
);

/// The version of a `pubspec.yaml`, without `+build`.
String pubspecVersion(String yaml) =>
    _pubspecLine.firstMatch(yaml)?.group(2) ??
    (throw const FormatException('pubspec.yaml sans « version: »'));

/// [yaml] at [version], without `+build`.
String withPubspecVersion(String yaml, String version) =>
    yaml.replaceFirstMapped(_pubspecLine, (m) => '${m[1]}$version');

final _appVersionLine = RegExp(
  r"^(const appVersion = ')([^']*)'",
  multiLine: true,
);

/// The `appVersion` constant declared in [dartSource].
String appVersionOf(String dartSource) =>
    _appVersionLine.firstMatch(dartSource)?.group(2) ??
    (throw const FormatException('constante « appVersion » introuvable'));

/// [dartSource] with `appVersion` at [version].
String withAppVersion(String dartSource, String version) =>
    dartSource.replaceFirstMapped(_appVersionLine, (m) => "${m[1]}$version'");
