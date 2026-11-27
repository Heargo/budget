#!/usr/bin/env bash
# Usage: scripts/close-ticket.sh <feature> <NN-slug> <CODE>
# Marks the ticket resolved, archives it (git mv) and ticks its roadmap line.
set -euo pipefail
feature=$1; slug=$2; code=$3
src=".scratch/$feature/issues/$slug.md"
dst=".scratch/archived/$feature/issues/$slug.md"
sed -i 's/^Status: .*/Status: resolved/' "$src"
mkdir -p "$(dirname "$dst")"
git add "$src"
git mv "$src" "$dst"
sed -i "s/^|   | \([0-9]*\) | \*\*$code\*\*/| ✓ | \1 | **$code**/" .scratch/ROADMAP.md
if [ -z "$(ls -A ".scratch/$feature/issues" 2>/dev/null)" ]; then
  git mv ".scratch/$feature/spec.md" ".scratch/archived/$feature/spec.md"
  rmdir ".scratch/$feature/issues" ".scratch/$feature" 2>/dev/null || true
fi
