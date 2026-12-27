#!/usr/bin/env bash
# The build number (versionCode): the number of commits of HEAD. The only place
# that computes it, for the just recipes and the CI. A shallow clone would give
# a smaller number than the one already published: refused.
set -euo pipefail

cd "$(dirname "$0")/.."

if ! shallow=$(git rev-parse --is-shallow-repository); then
  echo "build-number: not a git repository" >&2
  exit 1
fi
if [ "$shallow" != false ]; then
  echo "build-number: shallow clone, fetch the full history (git fetch --unshallow)" >&2
  exit 1
fi
git rev-list --count HEAD || exit 1
