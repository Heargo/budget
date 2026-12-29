#!/usr/bin/env bash
# Usage: scripts/check-aab-signature.sh <file.aab>
# Checks that the bundle is signed by the release key, read from the BUDGET_*
# variables (docs/dev/release.md). Prints no secret.
set -euo pipefail

die() {
  echo "check-aab-signature: $1" >&2
  exit 1
}

for name in BUDGET_KEYSTORE BUDGET_KEYSTORE_PASSWORD BUDGET_KEY_ALIAS; do
  [ -n "${!name:-}" ] || die "$name is not set"
done

english=(-J-Duser.language=en)
fingerprint() { grep -oE 'SHA-?256: *([0-9A-F]{2}:){31}[0-9A-F]{2}' | head -n 1 | grep -oE '([0-9A-F]{2}:){31}[0-9A-F]{2}'; }

verified=$(jarsigner "${english[@]}" -verify "$1") || die "invalid signature: $1"
grep -q '^jar verified' <<<"$verified" || die "not signed: $1"

signer=$(keytool "${english[@]}" -printcert -jarfile "$1" | fingerprint) ||
  die "cannot read the certificate of $1"
release=$(keytool "${english[@]}" -list -v -keystore "$BUDGET_KEYSTORE" \
  -storepass:env BUDGET_KEYSTORE_PASSWORD -alias "$BUDGET_KEY_ALIAS" | fingerprint) ||
  die "cannot read the release key"
[ "$signer" = "$release" ] || die "signed by another key than the release key: $1"
echo "signed by the release key: $1"
