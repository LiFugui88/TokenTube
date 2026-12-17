#!/bin/bash
# Package a previously built release without Finder metadata or resource forks.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p dist
archives=()
for bundle in TokenTubeClassic.saver TokenTubeDesktop.app; do
  path="build/$bundle"
  codesign --verify --strict "$path"
  version=$(plutil -extract CFBundleShortVersionString raw "$path/Contents/Info.plist")
  file="${bundle%.*}-v$version-macOS-arm64.zip"
  ditto -c -k --norsrc --noextattr --keepParent "$path" "dist/$file"
  archives+=("$file")
done
cd dist
shasum -a 256 "${archives[@]}" > SHA256SUMS.txt
shasum -a 256 -c SHA256SUMS.txt
