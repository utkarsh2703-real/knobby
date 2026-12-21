#!/bin/bash
# Zips and signs dist/Knobby.app for the in-app updater. Usage: make-update.sh <version>
# The key comes from KNOBBY_UPDATE_KEY, or from the login Keychain.
set -euo pipefail
cd "$(dirname "$0")/.."
version="${1-0.0.0}"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "invalid version: $version" >&2; exit 1; }
zip="dist/Knobby-$version.zip"
key="${KNOBBY_UPDATE_KEY:-$(security find-generic-password -s "Knobby update key" -w)}"
unset KNOBBY_UPDATE_KEY
ditto -c -k --keepParent dist/Knobby.app "$zip"
KNOBBY_UPDATE_KEY="$key" swift Scripts/sign-update.swift "$zip" dist/Knobby.app/Contents/Info.plist
