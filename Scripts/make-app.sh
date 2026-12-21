#!/bin/bash
# Builds dist/Knobby.app. Usage: make-app.sh <version>
set -euo pipefail
cd "$(dirname "$0")/.."
version="${1-0.0.0}"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "invalid version: $version" >&2; exit 1; }
app="dist/Knobby.app"

swift build -c release --product Knobby
binary="$(swift build -c release --show-bin-path)/Knobby"

# Or files removed since the last build would stay in the app.
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$binary" "$app/Contents/MacOS/Knobby"
# Drop debug symbols before signing so local build paths stay out of the shipped binary.
strip -S "$app/Contents/MacOS/Knobby"
cp Resources/Info.plist "$app/Contents/Info.plist"
cp Resources/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
plutil -replace CFBundleShortVersionString -string "$version" "$app/Contents/Info.plist"
plutil -replace CFBundleVersion -string "$version" "$app/Contents/Info.plist"
# A fixed certificate lets macOS remember the audio permission between builds.
# Without it (on another Mac, say) the app still works but asks again after each build.
identity="Knobby Signing"
security find-certificate -c "$identity" >/dev/null 2>&1 || identity="-"
codesign --force --options runtime --sign "$identity" "$app"
codesign --verify --strict "$app"
echo "Built $app ($version)"
