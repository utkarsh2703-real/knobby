#!/bin/bash
# Builds, signs and publishes a version. Usage: release.sh <version>
# Runs on the owner's Mac, because the signing keys never leave its keychain.
set -euo pipefail
cd "$(dirname "$0")/.."
version="${1-}"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "usage: release.sh <version>" >&2; exit 1; }
[[ -z "$(git status --porcelain)" ]] || { echo "commit your changes first" >&2; exit 1; }
git fetch --quiet origin main
[[ "$(git rev-parse HEAD)" == "$(git rev-parse origin/main)" ]] || { echo "push main first" >&2; exit 1; }

make test
make app VERSION="$version"
# With any other signature, macOS would ask everyone for the audio permission again.
signature="$(codesign -dvv dist/Knobby.app 2>&1)"
grep -q "^Authority=Knobby Signing$" <<< "$signature" || { echo "not signed with Knobby Signing" >&2; exit 1; }
Scripts/make-dmg.sh "$version"
Scripts/make-update.sh "$version"
gh release create "v$version" "dist/Knobby-$version.dmg" "dist/Knobby-$version.zip" "dist/Knobby-$version.zip.sig" \
  --target "$(git rev-parse HEAD)" --title "v$version" --generate-notes
