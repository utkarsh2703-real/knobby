#!/bin/bash
# Builds, signs and stages a draft release, then starts the approval workflow.
# Usage: release.sh <version>
# Runs on the owner's Mac, because the signing keys never leave its keychain.
set -euo pipefail
cd "$(dirname "$0")/.."
version="${1-}"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "usage: release.sh <version>" >&2; exit 1; }
[[ -z "$(git status --porcelain)" ]] || { echo "commit your changes first" >&2; exit 1; }
git fetch --quiet origin main
commit="$(git rev-parse HEAD)"
[[ "$commit" == "$(git rev-parse origin/main)" ]] || { echo "push main first" >&2; exit 1; }

tag="v$version"
if git rev-parse -q --verify "refs/tags/$tag" >/dev/null; then
  echo "tag $tag already exists locally" >&2
  exit 1
fi
if [[ -n "$(git ls-remote --tags origin "refs/tags/$tag")" ]]; then
  echo "tag $tag already exists on origin" >&2
  exit 1
fi
# Listing releases via the API also catches drafts, which don't have a git tag yet.
existing_releases="$(gh api 'repos/{owner}/{repo}/releases' --paginate --jq '.[].tag_name')"
if grep -Fxq "$tag" <<< "$existing_releases"; then
  echo "release $tag already exists" >&2
  exit 1
fi

make test
make app VERSION="$version"
# With any other signature, macOS would ask everyone for the audio permission again.
signature="$(codesign -dvv dist/Knobby.app 2>&1)"
grep -q "^Authority=Knobby Signing$" <<< "$signature" || { echo "not signed with Knobby Signing" >&2; exit 1; }
Scripts/make-dmg.sh "$version"
Scripts/make-update.sh "$version"
gh release create "$tag" "dist/Knobby-$version.dmg" "dist/Knobby-$version.zip" "dist/Knobby-$version.zip.sig" \
  --draft --target "$commit" --title "$tag" --generate-notes
gh workflow run release.yml --ref main -f "version=$version" -f "commit=$commit"

repo_url="$(gh repo view --json url --jq .url)"
echo "Draft release $tag created. The owner must approve it before it goes public:"
echo "$repo_url/actions/workflows/release.yml"
