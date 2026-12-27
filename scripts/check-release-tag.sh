#!/usr/bin/env bash
# Usage: scripts/check-release-tag.sh <tag>
# Refuses to publish HEAD unless <tag> is "v" + the version of pubspec.yaml and
# HEAD is a merge commit of main itself (not a commit of develop that main
# contains). release.yml then recomputes the version from HEAD^1.
set -euo pipefail

die() {
  echo "check-release-tag: $1" >&2
  exit 1
}

tag=${1:-}
[[ $tag =~ ^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]] ||
  die "expected a vX.Y.Z tag, got \"$tag\""

version=$(sed -nE 's/^version: *([^ +#]+).*/\1/p' pubspec.yaml)
[ "$tag" = "v$version" ] || die "$tag does not match version $version of pubspec.yaml"

head=$(git rev-parse HEAD)
commits=$(git rev-list --first-parent origin/main)
grep -qxF "$head" <<<"$commits" || die "$tag is not on a commit of main"
git rev-parse -q --verify 'HEAD^2' >/dev/null ||
  die "$tag is not on a merge commit: main only takes pull requests, merged with a merge commit"
